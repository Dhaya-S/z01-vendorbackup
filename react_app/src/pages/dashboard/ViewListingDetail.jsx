import React from 'react';
import { 
  ArrowLeft, 
  MapPin, 
  Clock, 
  UserCheck, 
  ShieldCheck, 
  Truck, 
  Info,
  ChevronRight,
  FileText
} from 'lucide-react';

export default function ViewListingDetail({ listing, onBack }) {
  const images = [
    listing.image_1,
    listing.image_2,
    listing.image_3,
    listing.image_4,
    listing.image_5
  ].filter(url => !!url);

  const isEquipment = listing.category === 'Equipment';

  return (
    <div className="p-8 md:p-12 max-w-6xl mx-auto w-full animate-in fade-in slide-in-from-bottom-4">
      <button onClick={onBack} className="flex items-center gap-2 text-slate-400 hover:text-slate-600 font-bold text-sm mb-10 transition-colors group">
        <ArrowLeft className="w-4 h-4 group-hover:-translate-x-1 transition-transform" />
        Back to Listings
      </button>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-16">
        {/* Left: Photos */}
        <div className="space-y-6">
          <div className="aspect-[4/3] rounded-[2.5rem] overflow-hidden bg-slate-100 shadow-2xl shadow-slate-200">
            {images.length > 0 ? (
              <img src={images[0]} alt={listing.listing_title} className="w-full h-full object-cover" />
            ) : (
              <div className="w-full h-full flex items-center justify-center text-slate-300">No Image</div>
            )}
          </div>
          
          <div className="grid grid-cols-4 gap-4">
            {images.slice(1).map((src, i) => (
              <div key={i} className="aspect-square rounded-2xl overflow-hidden bg-slate-100 border-2 border-transparent hover:border-primary transition-all cursor-pointer">
                <img src={src} alt={`${listing.listing_title} ${i+2}`} className="w-full h-full object-cover" />
              </div>
            ))}
          </div>
        </div>

        {/* Right: Info */}
        <div className="flex flex-col">
          <div className="mb-8">
            <span className="text-[10px] font-bold text-primary px-3 py-1 bg-purple-50 rounded-lg uppercase tracking-[0.2em] mb-4 inline-block">
              {listing.category} • {listing.sub_category}
            </span>
            <h2 className="text-4xl font-bold text-slate-900 leading-tight mb-4">{listing.listing_title}</h2>
            <p className="text-slate-500 italic leading-relaxed text-lg">{listing.short_description}</p>
          </div>

          <div className="grid grid-cols-3 gap-4 mb-10">
            <PricingBox value={`₹${listing.price_per_hour}`} label="/hour" />
            <PricingBox value={`₹${listing.price_per_day}`} label="/day" />
            {!isEquipment ? (
              <PricingBox value={`${listing.minimum_booking_hours}h`} label="Min Book" />
            ) : (
              <PricingBox value={`${listing.quantity || 1}`} label="Quantity" />
            )}
          </div>

          <div className="space-y-8">
            {listing.category === 'Equipment' ? (
              <section className="bg-slate-50 p-6 rounded-3xl border border-slate-100">
                <h4 className="text-xs font-bold text-slate-400 uppercase tracking-widest mb-4">Specifications</h4>
                <div className="grid grid-cols-2 gap-y-4 mb-6">
                  <SpecItem label="Brand" value={listing.brand} />
                  <SpecItem label="Model" value={listing.model} />
                </div>
                {listing.amenities && listing.amenities.length > 0 && (
                  <div className="space-y-2 mb-6">
                    <p className="text-[10px] text-slate-400 uppercase font-bold mb-2">What's Included</p>
                    <div className="flex flex-wrap gap-2">
                      {listing.amenities.map(a => (
                        <span key={a} className="px-3 py-1 bg-white border border-slate-100 rounded-lg text-[10px] font-bold text-slate-600">
                          {a}
                        </span>
                      ))}
                    </div>
                  </div>
                )}
                <div className="mt-2">
                  <p className="text-[10px] text-slate-400 uppercase font-bold mb-1">Full Specs</p>
                  <p className="text-sm font-medium text-slate-700 whitespace-pre-line">{listing.specifications || 'N/A'}</p>
                </div>
              </section>
            ) : listing.category === 'Studio' ? (
              <section className="bg-slate-50 p-6 rounded-3xl border border-slate-100">
                <h4 className="text-xs font-bold text-slate-400 uppercase tracking-widest mb-4">Studio Details</h4>
                <div className="grid grid-cols-2 gap-4 mb-6">
                  <SpecItem label="Area" value={`${listing.area_sqft} sq ft`} />
                  <SpecItem label="Capacity" value={`${listing.capacity} people`} />
                </div>
                {listing.amenities && listing.amenities.length > 0 && (
                  <div className="space-y-2">
                    <p className="text-[10px] text-slate-400 uppercase font-bold mb-2">Amenities</p>
                    <div className="flex flex-wrap gap-2">
                      {listing.amenities.map(a => (
                        <span key={a} className="px-3 py-1 bg-white border border-slate-100 rounded-lg text-[10px] font-bold text-slate-600">
                          {a}
                        </span>
                      ))}
                    </div>
                  </div>
                )}
              </section>
            ) : (
              <section className="bg-slate-50 p-6 rounded-3xl border border-slate-100">
                <h4 className="text-xs font-bold text-slate-400 uppercase tracking-widest mb-4">Experience & Details</h4>
                {listing.amenities && listing.amenities.length > 0 && (
                  <div className="space-y-2 mb-6">
                    <p className="text-[10px] text-slate-400 uppercase font-bold mb-2">Skills & Services</p>
                    <div className="flex flex-wrap gap-2">
                      {listing.amenities.map(a => (
                        <span key={a} className="px-3 py-1 bg-white border border-slate-100 rounded-lg text-[10px] font-bold text-slate-600">
                          {a}
                        </span>
                      ))}
                    </div>
                  </div>
                )}
                <div className="mt-2">
                  <p className="text-[10px] text-slate-400 uppercase font-bold mb-1">Background</p>
                  <p className="text-sm font-medium text-slate-700 whitespace-pre-line">{listing.specifications || 'N/A'}</p>
                </div>
              </section>
            )}

            <section className="space-y-4">
              <div className="flex items-start gap-4">
                <div className="w-10 h-10 bg-purple-50 rounded-xl flex items-center justify-center shrink-0">
                  <MapPin className="w-5 h-5 text-primary" />
                </div>
                <div>
                  <h4 className="text-sm font-bold text-slate-800">Location</h4>
                  <p className="text-xs text-slate-500 font-medium italic mt-1">{listing.location_address}</p>
                </div>
              </div>
              
              {!isEquipment && (
                <div className="flex items-start gap-4">
                  <div className="w-10 h-10 bg-blue-50 rounded-xl flex items-center justify-center shrink-0">
                    <Clock className="w-5 h-5 text-blue-500" />
                  </div>
                  <div>
                    <h4 className="text-sm font-bold text-slate-800">Operating Hours</h4>
                    <p className="text-xs text-slate-500 font-medium italic mt-1">{listing.opening_time} - {listing.closing_time}</p>
                  </div>
                </div>
              )}
            </section>
          </div>
        </div>
      </div>

      <div className="mt-16 pt-16 border-t border-slate-100 grid grid-cols-1 md:grid-cols-2 gap-12">
        <div className="space-y-6">
          <h3 className="text-xl font-bold text-slate-800 flex items-center gap-2">
            <Info className="w-5 h-5 text-primary" />
            Rules & Policies
          </h3>
          <div className="bg-slate-50 p-8 rounded-[2rem] border border-slate-100">
            <p className="text-sm font-medium text-slate-600 leading-relaxed italic mb-8">
              "{listing.rules || 'Standard platform rules apply.'}"
            </p>
            <div className="flex items-center justify-between p-4 bg-white border border-slate-100 rounded-2xl">
              <div>
                <p className="text-[10px] font-bold text-slate-400 uppercase tracking-widest mb-1">Cancellation Policy</p>
                <p className="text-sm font-bold text-slate-800 capitalize">{listing.cancellation_policy}</p>
              </div>
              <ChevronRight className="w-5 h-5 text-slate-200" />
            </div>
          </div>
        </div>

        <div className="space-y-6">
          <h3 className="text-xl font-bold text-slate-800 flex items-center gap-2">
            <ShieldCheck className="w-5 h-5 text-primary" />
            Rental Requirements
          </h3>
          <div className="space-y-3">
            <RequirementItem icon={UserCheck} active={listing.id_verification_required} label="Identity Verification Required" />
            <RequirementItem icon={ShieldCheck} active={listing.insurance_required} label="Equipment Insurance Required" />
            <RequirementItem icon={Clock} active={true} label={`Minimum Renter Age: ${listing.min_age}+`} />
            <RequirementItem icon={Truck} active={listing.delivery_available} label="Delivery to Location Available" />
          </div>

          {listing.terms_pdf_url && (
            <a 
              href={listing.terms_pdf_url} 
              target="_blank" 
              rel="noreferrer"
              className="mt-8 flex items-center gap-3 p-4 bg-slate-900 text-white rounded-2xl hover:bg-slate-800 transition-all group"
            >
              <FileText className="w-5 h-5 group-hover:scale-110 transition-transform" />
              <span className="text-sm font-bold">View Custom Terms & Conditions</span>
            </a>
          )}
        </div>
      </div>
    </div>
  );
}

function PricingBox({ value, label }) {
  return (
    <div className="bg-white border border-slate-100 p-4 rounded-2xl text-center shadow-sm">
      <p className="text-xl font-bold text-primary leading-none mb-1">{value}</p>
      <p className="text-[10px] font-bold text-slate-400 uppercase tracking-tighter">{label}</p>
    </div>
  );
}

function SpecItem({ label, value }) {
  return (
    <div>
      <p className="text-[10px] text-slate-400 uppercase font-bold mb-1">{label}</p>
      <p className="text-sm font-bold text-slate-800">{value}</p>
    </div>
  );
}

function RequirementItem({ icon: Icon, active, label }) {
  return (
    <div className={`flex items-center gap-4 p-4 rounded-2xl border transition-all ${
      active ? 'bg-white border-slate-100 text-slate-800' : 'bg-slate-50 border-transparent text-slate-300'
    }`}>
      <div className={`p-2 rounded-lg ${active ? 'bg-purple-50 text-primary' : 'bg-slate-100 text-slate-300'}`}>
        <Icon className="w-4 h-4" />
      </div>
      <span className="text-xs font-bold leading-none">{label}</span>
    </div>
  );
}
