import React, { useState } from 'react';
import { supabase } from '../../supabase';
import {
  ArrowLeft,
  MapPin,
  ChevronRight,
  ChevronLeft,
  CheckCircle,
  UploadCloud,
  FileText,
  Clock,
  Briefcase,
  Camera,
  Loader2,
  Trash2,
  Package
} from 'lucide-react';

export default function CreateListingForm({ vendorId, editingData, onCancel, onSaved }) {
  const [currentStep, setCurrentStep] = useState(1);
  const totalSteps = 8;
  const [isLoading, setIsLoading] = useState(false);

  const [formData, setFormData] = useState({
    category: editingData?.category || '',
    listing_title: editingData?.listing_title || '',
    sub_category: editingData?.sub_category || '',
    short_description: editingData?.short_description || '',
    area_sqft: editingData?.area_sqft || '',
    capacity: editingData?.capacity || '',
    amenities: editingData?.amenities || [],
    brand: editingData?.brand || '',
    model: editingData?.model || '',
    specifications: editingData?.specifications || '',
    quantity: editingData?.quantity || '1',
    deposit_amount: editingData?.deposit_amount || '',
    price_per_hour: editingData?.price_per_hour || '',
    price_per_day: editingData?.price_per_day || '',
    minimum_booking_hours: editingData?.minimum_booking_hours || '1',
    cancellation_policy: editingData?.cancellation_policy || 'flexible',
    opening_time: editingData?.opening_time || '09:00',
    closing_time: editingData?.closing_time || '22:00',
    location_address: editingData?.location_address || '',
    delivery_available: editingData?.delivery_available || false,
    id_verification_required: editingData?.id_verification_required || false,
    min_age: editingData?.min_age || '18',
    insurance_required: editingData?.insurance_required || false,
    rules: editingData?.rules || '',
  });

  const [images, setImages] = useState(() => {
    if (editingData) {
      return [
        editingData.image_1 || null,
        editingData.image_2 || null,
        editingData.image_3 || null,
        editingData.image_4 || null,
        editingData.image_5 || null,
      ];
    }
    return [null, null, null, null, null];
  });
  const [termsPdf, setTermsPdf] = useState(editingData?.terms_pdf_url || null);

  const handleChange = (e) => {
    const { name, value, type, checked } = e.target;
    setFormData(prev => ({
      ...prev,
      [name]: type === 'checkbox' ? checked : value
    }));
  };

  const toggleAmenity = (amenity) => {
    setFormData(prev => {
      const amenities = prev.amenities.includes(amenity)
        ? prev.amenities.filter(a => a !== amenity)
        : [...prev.amenities, amenity];
      return { ...prev, amenities };
    });
  };

  const handleFileChange = (index, file) => {
    const newImages = [...images];
    newImages[index] = file;
    setImages(newImages);
  };

  const handleSave = async () => {
    if (!images[0]) {
      alert("At least the first primary photo must be uploaded.");
      return;
    }

    setIsLoading(true);
    try {
      const { data: { user } } = await supabase.auth.getUser();
      if (!user || !vendorId) throw new Error("Auth required");

      let imageUrls = [
        editingData?.image_1,
        editingData?.image_2,
        editingData?.image_3,
        editingData?.image_4,
        editingData?.image_5
      ];
      let pdfUrl = editingData?.terms_pdf_url;

      // Upload new images (skip existing URLs)
      for (let i = 0; i < 5; i++) {
        if (images[i] && typeof images[i] !== 'string') {
          const file = images[i];
          const fileExt = file.name.split('.').pop();
          const fileName = `${vendorId}_listing_${Date.now()}_${i}.${fileExt}`;

          const { error: uploadError } = await supabase.storage
            .from('vendor-listings')
            .upload(fileName, file);

          if (!uploadError) {
            const { data: { publicUrl } } = supabase.storage
              .from('vendor-listings')
              .getPublicUrl(fileName);
            imageUrls[i] = publicUrl;
          }
        } else if (images[i] === null) {
          imageUrls[i] = null;
        } else if (typeof images[i] === 'string') {
          imageUrls[i] = images[i];
        }
      }

      // Upload PDF (skip if already a URL)
      if (termsPdf && typeof termsPdf !== 'string') {
        const fileName = `${vendorId}_terms_${Date.now()}.pdf`;
        const { error: pdfError } = await supabase.storage
          .from('vendor-listings')
          .upload(fileName, termsPdf);

        if (!pdfError) {
          const { data: { publicUrl } } = supabase.storage
            .from('vendor-listings')
            .getPublicUrl(fileName);
          pdfUrl = publicUrl;
        }
      } else if (termsPdf === null) {
        pdfUrl = null;
      }

      const listingPayload = {
        vendor_id: vendorId,
        listing_title: formData.listing_title,
        short_description: formData.short_description,
        category: formData.category,
        sub_category: formData.sub_category,
        price_per_hour: parseFloat(formData.price_per_hour) || 0,
        price_per_day: parseFloat(formData.price_per_day) || 0,
        minimum_booking_hours: parseInt(formData.minimum_booking_hours) || 1,
        cancellation_policy: formData.cancellation_policy,
        rules: formData.rules,
        location_address: formData.location_address,
        delivery_available: formData.delivery_available,
        id_verification_required: formData.id_verification_required,
        min_age: parseInt(formData.min_age) || 18,
        insurance_required: formData.insurance_required,
        terms_pdf_url: pdfUrl,
        image_1: imageUrls[0],
        image_2: imageUrls[1],
        image_3: imageUrls[2],
        image_4: imageUrls[3],
        image_5: imageUrls[4],
        status: 'active',
        opening_time: formData.opening_time,
        closing_time: formData.closing_time,
      };

      if (formData.category === 'Studio') {
        listingPayload.area_sqft = parseInt(formData.area_sqft) || 0;
        listingPayload.capacity = parseInt(formData.capacity) || 0;
      } else if (formData.category === 'Equipment') {
        listingPayload.brand = formData.brand;
        listingPayload.model = formData.model;
        listingPayload.specifications = formData.specifications;
        listingPayload.quantity = parseInt(formData.quantity) || 1;
        listingPayload.deposit_amount = parseFloat(formData.deposit_amount) || 0;
      } else {
        listingPayload.specifications = formData.specifications;
      }
      listingPayload.amenities = formData.amenities;

      if (editingData) {
        const { error } = await supabase
          .from('vendor_listings')
          .update(listingPayload)
          .eq('id', editingData.id);
        if (error) throw error;
      } else {
        const { error } = await supabase
          .from('vendor_listings')
          .insert([listingPayload]);
        if (error) throw error;
      }

      alert("Listing saved successfully!");
      onSaved();
    } catch (error) {
      alert("Error saving: " + error.message);
    } finally {
      setIsLoading(false);
    }
  };

  const studioTypes = ['Green Screen', 'Photography', 'Recording', 'Podcast', 'Event', 'Other'];
  const equipmentTypes = ['Camera Body', 'Camera Lens', 'Lighting', 'Audio Gear', 'Drones', 'Other'];
  const manpowerTypes = ['Photographer', 'Videographer', 'Drone Pilot', 'Editor', 'Makeup Artist', 'Other'];
  const studioAmenities = ['WiFi', 'AC', 'Changing Room', 'Coffee Machine', 'Parking', 'Green Room', 'Makeup Room', 'Washroom', 'Sound Proofing', 'Natural Light', 'Blackout Curtains'];
  const equipmentIncluded = ['Battery', 'Charger', 'Memory Card', 'Camera Bag', 'Tripod', 'Lens Hood', 'Rain Cover', 'User Manual', 'Extra Cables'];
  const manpowerSkills = ['Color Grading', 'RAW Editing', 'Cinematography', 'Lighting Setup', 'Post-Processing', 'Retouching', 'Drone Licensed', 'Own Equipment', 'Travel Ready'];

  const stepProgress = (currentStep / totalSteps) * 100;

  return (
    <div className="p-8 md:p-12 max-w-4xl mx-auto w-full">
      <button onClick={onCancel} className="flex items-center gap-2 text-slate-400 hover:text-slate-600 font-bold text-sm mb-6 transition-colors group">
        <ArrowLeft className="w-4 h-4 group-hover:-translate-x-1 transition-transform" />
        Back to Listings
      </button>

      <h2 className="text-2xl font-bold text-slate-900 mb-8">{editingData ? 'Edit Listing' : 'Create New Listing'}</h2>

      {/* Progress Bar */}
      <div className="mb-10">
        <div className="flex justify-between text-[10px] font-bold text-slate-400 uppercase tracking-widest mb-2">
          <span>Step {currentStep} of {totalSteps}</span>
          <span>{Math.round(stepProgress)}% Complete</span>
        </div>
        <div className="h-1 bg-slate-100 rounded-full overflow-hidden">
          <div className="h-full bg-primary transition-all duration-500" style={{ width: `${stepProgress}%` }} />
        </div>
      </div>

      <div className="bg-white border border-slate-200 rounded-3xl p-8 md:p-12 shadow-sm min-h-[500px] flex flex-col">
        {/* Step 1: Type Selection */}
        {currentStep === 1 && (
          <div className="space-y-8 animate-in fade-in slide-in-from-bottom-4">
            <div className="text-center md:text-left">
              <h3 className="text-xl font-bold text-slate-800">What are you listing?</h3>
              <p className="text-slate-500 text-sm italic">Choose the primary category for your listing</p>
            </div>
            <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
              <TypeCard
                type="Studio"
                emoji="🏢"
                desc="Photography studios, work spaces, etc."
                isSelected={formData.category === 'Studio'}
                onClick={() => setFormData(prev => ({ ...prev, category: 'Studio', sub_category: '' }))}
              />
              <TypeCard
                type="Equipment"
                emoji="📷"
                desc="Cameras, lenses, lighting kits, etc."
                isSelected={formData.category === 'Equipment'}
                onClick={() => setFormData(prev => ({ ...prev, category: 'Equipment', sub_category: '' }))}
              />
              <TypeCard
                type="Manpower"
                emoji="👨‍💻"
                desc="Photographers, Videographers, Editors, etc."
                isSelected={formData.category === 'Manpower'}
                onClick={() => setFormData(prev => ({ ...prev, category: 'Manpower', sub_category: '' }))}
              />
            </div>
          </div>
        )}

        {/* Step 2: Overview */}
        {currentStep === 2 && (
          <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4">
            <div>
              <h3 className="text-xl font-bold text-slate-800">Overview</h3>
              <p className="text-slate-500 text-sm italic">Basic info about your listing</p>
            </div>
            <div className="space-y-4">
              <Input label="Listing Title *" name="listing_title" value={formData.listing_title} onChange={handleChange} placeholder="e.g. Pro Studio A with Infinity Cove" />
              <div>
                <label className="block text-sm font-bold text-slate-700 mb-1.5">Sub-Category *</label>
                <select
                  name="sub_category"
                  value={formData.sub_category}
                  onChange={handleChange}
                  className="w-full px-4 py-3 rounded-xl border border-slate-200 focus:border-primary outline-none bg-white font-medium"
                >
                  <option value="">Select type</option>
                  {(formData.category === 'Studio' ? studioTypes : formData.category === 'Equipment' ? equipmentTypes : manpowerTypes).map(t => (
                    <option key={t} value={t}>{t}</option>
                  ))}
                </select>
              </div>
              <Textarea label="Short Description *" name="short_description" value={formData.short_description} onChange={handleChange} placeholder="Describe your listing's best features..." rows={4} />
            </div>
          </div>
        )}

        {/* Step 3: Specific Details */}
        {currentStep === 3 && (
          <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4">
            <div>
              <h3 className="text-xl font-bold text-slate-800">{formData.category} Details</h3>
              <p className="text-slate-500 text-sm italic">Technical specifications and features</p>
            </div>
            {formData.category === 'Studio' ? (
              <div className="space-y-6">
                <div className="grid grid-cols-2 gap-4">
                  <Input label="Area (sq ft) *" name="area_sqft" value={formData.area_sqft} onChange={handleChange} placeholder="e.g. 500" type="number" />
                  <Input label="Capacity *" name="capacity" value={formData.capacity} onChange={handleChange} placeholder="e.g. 10" type="number" />
                </div>
                <div>
                  <label className="block text-sm font-bold text-slate-700 mb-4">Amenities</label>
                  <div className="flex flex-wrap gap-2">
                    {studioAmenities.map(a => (
                      <button
                        key={a}
                        type="button"
                        onClick={() => toggleAmenity(a)}
                        className={`px-4 py-2 rounded-xl text-xs font-bold transition-all border ${formData.amenities.includes(a)
                            ? 'bg-primary border-primary text-white shadow-md'
                            : 'bg-slate-50 border-slate-100 text-slate-600 hover:border-primary'
                          }`}
                      >
                        {a}
                      </button>
                    ))}
                  </div>
                </div>
              </div>
            ) : formData.category === 'Equipment' ? (
              <div className="space-y-6">
                <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                  <Input label="Brand *" name="brand" value={formData.brand} onChange={handleChange} placeholder="e.g. Sony" />
                  <Input label="Model *" name="model" value={formData.model} onChange={handleChange} placeholder="e.g. A7S III" />
                  <Input label="Quantity Available *" name="quantity" value={formData.quantity} onChange={handleChange} placeholder="1" type="number" />
                </div>
                <div>
                  <label className="block text-sm font-bold text-slate-700 mb-4">What's Included</label>
                  <div className="flex flex-wrap gap-2">
                    {equipmentIncluded.map(a => (
                      <button
                        key={a}
                        type="button"
                        onClick={() => toggleAmenity(a)}
                        className={`px-4 py-2 rounded-xl text-xs font-bold transition-all border ${formData.amenities.includes(a)
                            ? 'bg-primary border-primary text-white shadow-md'
                            : 'bg-slate-50 border-slate-100 text-slate-600 hover:border-primary'
                          }`}
                      >
                        {a}
                      </button>
                    ))}
                  </div>
                </div>
                <Textarea label="Specifications" name="specifications" value={formData.specifications} onChange={handleChange} placeholder="Technical specs, serial numbers, etc." rows={4} />
              </div>
            ) : (
              <div className="space-y-6">
                <div>
                  <label className="block text-sm font-bold text-slate-700 mb-4">Skills & Services</label>
                  <div className="flex flex-wrap gap-2">
                    {manpowerSkills.map(a => (
                      <button
                        key={a}
                        type="button"
                        onClick={() => toggleAmenity(a)}
                        className={`px-4 py-2 rounded-xl text-xs font-bold transition-all border ${formData.amenities.includes(a)
                            ? 'bg-primary border-primary text-white shadow-md'
                            : 'bg-slate-50 border-slate-100 text-slate-600 hover:border-primary'
                          }`}
                      >
                        {a}
                      </button>
                    ))}
                  </div>
                </div>
                <Textarea label="Experience & Skills" name="specifications" value={formData.specifications} onChange={handleChange} placeholder="Detail your experience, gear you own, previous work, etc." rows={6} />
              </div>
            )}
          </div>
        )}

        {/* Step 4: Pricing */}
        {currentStep === 4 && (
          <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4">
            <div>
              <h3 className="text-xl font-bold text-slate-800">Pricing & Hours</h3>
              <p className="text-slate-500 text-sm italic">Define your rates and availability</p>
            </div>
            <div className="space-y-6">
              <div className="grid grid-cols-2 gap-4">
                <Input label="Price per Hour (₹)" name="price_per_hour" value={formData.price_per_hour} onChange={handleChange} placeholder="e.g. 500" type="number" />
                <Input label="Price per Day (₹)" name="price_per_day" value={formData.price_per_day} onChange={handleChange} placeholder="e.g. 3000" type="number" />
              </div>

              {formData.category !== 'Equipment' && (
                <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                  <Input label="Opening Time" name="opening_time" value={formData.opening_time} onChange={handleChange} type="time" />
                  <Input label="Closing Time" name="closing_time" value={formData.closing_time} onChange={handleChange} type="time" />
                  <Input label="Min Booking Hours" name="minimum_booking_hours" value={formData.minimum_booking_hours} onChange={handleChange} type="number" />
                </div>
              )}

              <div>
                <label className="block text-sm font-bold text-slate-700 mb-1.5">Cancellation Policy</label>
                <select
                  name="cancellation_policy"
                  value={formData.cancellation_policy}
                  onChange={handleChange}
                  className="w-full px-4 py-3 rounded-xl border border-slate-200 focus:border-primary outline-none bg-white font-medium"
                >
                  <option value="flexible">Flexible - 24 hrs</option>
                  <option value="moderate">Moderate - 3 days</option>
                  <option value="strict">Strict - Non-refundable</option>
                </select>
              </div>
            </div>
          </div>
        )}

        {/* Step 5: Location */}
        {currentStep === 5 && (
          <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4">
            <div>
              <h3 className="text-xl font-bold text-slate-800">Location & Fulfillment</h3>
              <p className="text-slate-500 text-sm italic">Where creators can find you</p>
            </div>
            <div className="space-y-6">
              <Input label="Listing Address *" name="location_address" value={formData.location_address} onChange={handleChange} placeholder="Full address or city/landmark" />
              <ToggleRow
                title="Delivery Available"
                desc="You can deliver equipment to the client's location"
                checked={formData.delivery_available}
                onChange={(checked) => setFormData(prev => ({ ...prev, delivery_available: checked }))}
              />
            </div>
          </div>
        )}

        {/* Step 6: Requirements */}
        {currentStep === 6 && (
          <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4">
            <div>
              <h3 className="text-xl font-bold text-slate-800">Rental Requirements</h3>
              <p className="text-slate-500 text-sm italic">Trust and safety settings</p>
            </div>
            <div className="space-y-4">
              <ToggleRow
                title="ID Verification"
                desc="Require renters to verify identity via platform"
                checked={formData.id_verification_required}
                onChange={(checked) => setFormData(prev => ({ ...prev, id_verification_required: checked }))}
              />
              <ToggleRow
                title="Insurance Required"
                desc="Renter must provide proof of equipment insurance"
                checked={formData.insurance_required}
                onChange={(checked) => setFormData(prev => ({ ...prev, insurance_required: checked }))}
              />
              <Input label="Minimum Age" name="min_age" value={formData.min_age} onChange={handleChange} type="number" placeholder="18" />

              <div className="pt-4">
                <label className="block text-sm font-bold text-slate-700 mb-4">Terms and Conditions (PDF)</label>
                <div className="relative border-2 border-dashed border-slate-200 rounded-2xl p-8 flex flex-col items-center justify-center hover:bg-slate-50 transition-colors cursor-pointer">
                  <input
                    type="file"
                    accept=".pdf"
                    onChange={(e) => setTermsPdf(e.target.files[0])}
                    className="absolute inset-0 w-full h-full opacity-0 cursor-pointer"
                  />
                  {termsPdf ? (
                    typeof termsPdf === 'string' ? (
                      <FileText className="w-10 h-10 text-primary mb-2" />
                    ) : (
                      <FileText className="w-10 h-10 text-emerald-500 mb-2" />
                    )
                  ) : (
                    <UploadCloud className="w-10 h-10 text-slate-300 mb-2" />
                  )}
                  <p className="text-sm font-bold text-slate-700">
                    {termsPdf ? (typeof termsPdf === 'string' ? 'Existing Terms PDF' : termsPdf.name) : 'Upload custom Terms (PDF)'}
                  </p>
                  <p className="text-[10px] text-slate-400 mt-1 uppercase tracking-widest font-bold">Max size 5MB</p>
                </div>
              </div>
            </div>
          </div>
        )}

        {/* Step 7: Photos */}
        {currentStep === 7 && (
          <div className="space-y-6 animate-in fade-in slide-in-from-bottom-4">
            <div>
              <h3 className="text-xl font-bold text-slate-800">Visuals</h3>
              <p className="text-slate-500 text-sm italic">Add at least 1 primary photo (up to 5)</p>
            </div>
            <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-4">
              {[0, 1, 2, 3, 4].map(idx => (
                <div key={idx} className="aspect-square relative group">
                  <div className={`w-full h-full rounded-2xl border-2 border-dashed flex flex-col items-center justify-center transition-all ${images[idx] ? 'border-emerald-400 bg-emerald-50' : 'border-slate-200 hover:border-primary bg-slate-50'
                    }`}>
                    <input
                      type="file"
                      accept="image/*"
                      onChange={(e) => handleFileChange(idx, e.target.files[0])}
                      className="absolute inset-0 w-full h-full opacity-0 cursor-pointer z-10"
                    />
                    {images[idx] ? (
                      <div className="w-full h-full overflow-hidden rounded-2xl">
                        {typeof images[idx] === 'string' ? (
                          <img src={images[idx]} alt={`Preview ${idx + 1}`} className="w-full h-full object-cover" />
                        ) : (
                          <div className="w-full h-full flex flex-col items-center justify-center bg-emerald-50">
                            <CheckCircle className="w-8 h-8 text-emerald-500 mb-1" />
                            <p className="text-[8px] font-bold text-emerald-600 truncate max-w-full px-1">{images[idx].name}</p>
                          </div>
                        )}
                      </div>
                    ) : (
                      <div className="text-center">
                        <Camera className="w-8 h-8 text-slate-300 mx-auto mb-1" />
                        <p className="text-[10px] font-bold text-slate-400 uppercase tracking-tighter">Photo {idx + 1}</p>
                      </div>
                    )}
                  </div>
                  {images[idx] && (
                    <button
                      onClick={() => handleFileChange(idx, null)}
                      className="absolute -top-2 -right-2 w-6 h-6 bg-rose-500 text-white rounded-full flex items-center justify-center shadow-lg hover:bg-rose-600 transition-colors z-20"
                    >
                      <Trash2 className="w-3.5 h-3.5" />
                    </button>
                  )}
                </div>
              ))}
            </div>
          </div>
        )}

        {/* Step 8: Review */}
        {currentStep === 8 && (
          <div className="space-y-8 animate-in fade-in slide-in-from-bottom-4">
            <div className="text-center">
              <div className="w-16 h-16 bg-emerald-100 text-emerald-600 rounded-full flex items-center justify-center mx-auto mb-4">
                <Briefcase className="w-8 h-8" />
              </div>
              <h3 className="text-2xl font-bold text-slate-800">Final Review</h3>
              <p className="text-slate-500 text-sm italic">Double check everything before publishing</p>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-8 bg-slate-50 p-6 rounded-3xl border border-slate-100">
              <ReviewItem label="Title" value={formData.listing_title} />
              <ReviewItem label="Type" value={`${formData.category} - ${formData.sub_category}`} />
              <ReviewItem label="Pricing" value={`₹${formData.price_per_hour}/hr | ₹${formData.price_per_day}/day`} />
              <ReviewItem label="Address" value={formData.location_address} />
              <ReviewItem
                label={formData.category === 'Studio' ? 'Amenities' : formData.category === 'Equipment' ? 'Included' : 'Skills'}
                value={formData.amenities.join(', ') || 'None'}
              />
              {formData.category !== 'Equipment' && (
                <ReviewItem label="Hours" value={`${formData.opening_time} to ${formData.closing_time}`} />
              )}
              <ReviewItem label="Min Age" value={`${formData.min_age}+`} />
            </div>

            <Textarea label="Operating Rules & Policies" name="rules" value={formData.rules} onChange={handleChange} placeholder="e.g. No smoking, bring your own sound engineer..." rows={4} />
          </div>
        )}

        <div className="mt-auto pt-12 flex justify-between items-center bg-white">
          {currentStep > 1 ? (
            <button
              onClick={() => setCurrentStep(prev => prev - 1)}
              className="flex items-center gap-2 text-slate-500 font-bold text-sm hover:text-slate-900 transition-colors py-2 px-4"
            >
              <ChevronLeft className="w-4 h-4" />
              Previous
            </button>
          ) : <div />}

          <button
            onClick={() => {
              if (currentStep < totalSteps) setCurrentStep(prev => prev + 1);
              else handleSave();
            }}
            disabled={isLoading || (currentStep === 1 && !formData.category)}
            className="flex items-center gap-2 bg-slate-900 text-white font-bold px-8 py-4 rounded-2xl shadow-xl shadow-slate-200 hover:bg-slate-800 disabled:opacity-50 disabled:cursor-not-allowed transition-all active:scale-95"
          >
            {isLoading ? <Loader2 className="w-5 h-5 animate-spin" /> : (
              <>
                {currentStep === totalSteps ? 'Publish Listing' : 'Continue'}
                {currentStep < totalSteps && <ChevronRight className="w-4 h-4" />}
              </>
            )}
          </button>
        </div>
      </div>
    </div>
  );
}

function TypeCard({ type, emoji, desc, isSelected, onClick }) {
  return (
    <button
      onClick={onClick}
      className={`p-8 rounded-3xl text-center transition-all duration-300 group ${isSelected
          ? 'bg-purple-50 border-2 border-primary shadow-xl shadow-primary/5'
          : 'bg-slate-50 border-2 border-transparent hover:border-slate-200'
        }`}
    >
      <div className="text-5xl mb-6 group-hover:scale-110 transition-transform">{emoji}</div>
      <h4 className={`text-xl font-bold mb-2 ${isSelected ? 'text-primary' : 'text-slate-800'}`}>{type}</h4>
      <p className="text-xs text-slate-400 leading-relaxed max-w-[140px] mx-auto font-medium">{desc}</p>
    </button>
  );
}

function Input({ label, ...props }) {
  return (
    <div>
      <label className="block text-sm font-bold text-slate-700 mb-1.5">{label}</label>
      <input
        className="w-full px-4 py-3 rounded-xl border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none transition-all font-medium placeholder:text-slate-300"
        {...props}
      />
    </div>
  );
}

function Textarea({ label, ...props }) {
  return (
    <div>
      <label className="block text-sm font-bold text-slate-700 mb-1.5">{label}</label>
      <textarea
        className="w-full px-4 py-3 rounded-xl border border-slate-200 focus:border-primary focus:ring-1 focus:ring-primary outline-none transition-all font-medium placeholder:text-slate-300 resize-none"
        {...props}
      />
    </div>
  );
}

function ToggleRow({ title, desc, checked, onChange }) {
  return (
    <div className={`p-5 rounded-2xl border transition-all flex items-center justify-between ${checked ? 'bg-purple-50 border-primary/30' : 'bg-slate-50 border-slate-100'
      }`}>
      <div>
        <h4 className="text-sm font-bold text-slate-800">{title}</h4>
        <p className="text-[10px] text-slate-400 font-bold uppercase tracking-wider mt-0.5">{desc}</p>
      </div>
      <label className="relative inline-flex items-center cursor-pointer">
        <input type="checkbox" checked={checked} onChange={(e) => onChange(e.target.checked)} className="sr-only peer" />
        <div className="w-11 h-6 bg-slate-200 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full rtl:peer-checked:after:-translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:start-[2px] after:bg-white after:border-gray-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-primary"></div>
      </label>
    </div>
  );
}

function ReviewItem({ label, value }) {
  return (
    <div>
      <p className="text-[10px] font-bold text-slate-400 uppercase tracking-widest mb-1">{label}</p>
      <p className="text-sm font-bold text-slate-800">{value || 'N/A'}</p>
    </div>
  );
}
