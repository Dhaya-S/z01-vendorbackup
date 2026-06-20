import React, { useState, useEffect } from 'react';
import { supabase } from '../../supabase';
import { 
  Plus, 
  Search, 
  Filter, 
  MoreVertical, 
  LayoutGrid, 
  List as ListIcon,
  Camera,
  DoorOpen,
  Trash2,
  Edit,
  Eye,
  Loader2,
  Inbox
} from 'lucide-react';
import CreateListingForm from './CreateListingForm';
import ViewListingDetail from './ViewListingDetail';

export default function ListingsPage() {
  const [showCreateForm, setShowCreateForm] = useState(false);
  const [editingListing, setEditingListing] = useState(null);
  const [viewingListing, setViewingListing] = useState(null);
  const [listings, setListings] = useState([]);
  const [isLoading, setIsLoading] = useState(true);
  const [vendorId, setVendorId] = useState(null);

  useEffect(() => {
    loadVendorAndListings();
  }, []);

  async function loadVendorAndListings() {
    setIsLoading(true);
    try {
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) return;

      const { data: vendor } = await supabase
        .from('vendors')
        .select('id')
        .eq('user_id', user.id)
        .maybeSingle();

      if (vendor) {
        setVendorId(vendor.id);
        
        // Load initial listings
        const { data: initialListings } = await supabase
          .from('vendor_listings')
          .select('*')
          .eq('vendor_id', vendor.id)
          .order('created_at', { ascending: false });
        
        setListings(initialListings || []);

        // Real-time subscription
        const subscription = supabase
          .channel('vendor_listings_changes')
          .on('postgres_changes', { 
            event: '*', 
            schema: 'public', 
            table: 'vendor_listings',
            filter: `vendor_id=eq.${vendor.id}`
          }, (payload) => {
            if (payload.eventType === 'INSERT') {
              setListings(prev => [payload.new, ...prev]);
            } else if (payload.eventType === 'DELETE') {
              setListings(prev => prev.filter(l => l.id !== payload.old.id));
            } else if (payload.eventType === 'UPDATE') {
              setListings(prev => prev.map(l => l.id === payload.new.id ? payload.new : l));
            }
          })
          .subscribe();

        return () => {
          supabase.removeChannel(subscription);
        };
      }
    } catch (error) {
      console.error("Error loading listings:", error);
    } finally {
      setIsLoading(false);
    }
  }

  async function handleDeleteListing(id) {
    if (window.confirm("Delete Listing? This action cannot be undone.")) {
      try {
        await supabase.from('vendor_listings').delete().eq('id', id);
        // State will update via Real-time subscription
      } catch (error) {
        alert("Error deleting listing: " + error.message);
      }
    }
  }

  if (showCreateForm || editingListing) {
    return (
      <CreateListingForm 
        vendorId={vendorId}
        editingData={editingListing}
        onCancel={() => {
          setShowCreateForm(false);
          setEditingListing(null);
        }}
        onSaved={() => {
          setShowCreateForm(false);
          setEditingListing(null);
        }}
      />
    );
  }

  if (viewingListing) {
    return (
      <ViewListingDetail 
        listing={viewingListing}
        onBack={() => setViewingListing(null)}
      />
    );
  }

  return (
    <div className="p-8 md:p-12 max-w-7xl mx-auto w-full">
      {/* Header */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-6 mb-10">
        <div>
          <h2 className="text-3xl font-bold tracking-tight text-slate-900">Listings</h2>
          <p className="text-slate-500 mt-1 font-medium">Manage your studio and equipment listings</p>
        </div>
        
        <button 
          onClick={() => setShowCreateForm(true)}
          className="flex items-center justify-center gap-2 bg-primary text-white font-bold px-6 py-3.5 rounded-xl shadow-lg shadow-primary/25 hover:bg-primary/90 transition-all active:scale-95"
        >
          <Plus className="w-5 h-5" />
          Create Listing
        </button>
      </div>

      {/* Toolbar */}
      <div className="flex flex-col md:flex-row gap-4 mb-8">
        <div className="flex-1 relative group">
          <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400 group-focus-within:text-primary transition-colors" />
          <input 
            type="text" 
            placeholder="Search listings..." 
            className="w-full bg-white border border-slate-200 rounded-xl pl-11 pr-4 py-3 text-sm focus:ring-2 focus:ring-primary/20 focus:border-primary outline-none transition-all shadow-sm" 
          />
        </div>
        <div className="flex gap-2">
          <button className="flex items-center gap-2 bg-white border border-slate-200 rounded-xl px-4 py-3 text-sm font-bold text-slate-700 shadow-sm hover:bg-slate-50">
            <Filter className="w-4 h-4 text-slate-400" />
            Category
          </button>
          <div className="bg-white border border-slate-200 rounded-xl p-1 flex shadow-sm">
            <button className="p-2 bg-slate-100 rounded-lg text-primary shadow-inner">
              <LayoutGrid className="w-4 h-4" />
            </button>
            <button className="p-2 text-slate-400 hover:text-slate-600">
              <ListIcon className="w-4 h-4" />
            </button>
          </div>
        </div>
      </div>

      {isLoading ? (
        <div className="h-64 flex items-center justify-center">
          <Loader2 className="w-10 h-10 animate-spin text-primary" />
        </div>
      ) : listings.length === 0 ? (
        <div className="bg-white border border-slate-100 rounded-3xl p-16 text-center shadow-sm">
          <div className="w-20 h-20 bg-slate-50 rounded-full flex items-center justify-center mx-auto mb-6">
            <Inbox className="w-10 h-10 text-slate-200" />
          </div>
          <h3 className="text-xl font-bold text-slate-800 mb-2">No listings yet</h3>
          <p className="text-slate-500 max-w-sm mx-auto mb-8">Create your first studio or equipment listing to start receiving bookings from creators around the world.</p>
          <button 
            onClick={() => setShowCreateForm(true)}
            className="inline-flex items-center gap-2 bg-primary text-white font-bold px-8 py-4 rounded-2xl shadow-lg shadow-primary/20"
          >
            <Plus className="w-5 h-5" />
            Create First Listing
          </button>
        </div>
      ) : (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-6">
          {listings.map((listing) => (
            <ListingCard 
              key={listing.id} 
              listing={listing} 
              onView={() => setViewingListing(listing)}
              onEdit={() => setEditingListing(listing)}
              onDelete={() => handleDeleteListing(listing.id)}
            />
          ))}
        </div>
      )}
    </div>
  );
}

function ListingCard({ listing, onView, onEdit, onDelete }) {
  const [showOptions, setShowOptions] = useState(false);
  const isEquipment = listing.category === 'Equipment';
  const status = listing.status || 'draft';
  
  const statusColors = {
    active: 'bg-emerald-500',
    draft: 'bg-amber-500',
    inactive: 'bg-slate-400',
  };

  return (
    <div className="bg-white rounded-3xl border border-slate-100 overflow-hidden shadow-sm hover:shadow-xl transition-all duration-300 group flex flex-col">
      <div className="relative h-48 bg-slate-100 shrink-0">
        {listing.image_1 ? (
          <img src={listing.image_1} alt={listing.listing_title} className="w-full h-full object-cover transition-transform duration-500 group-hover:scale-110" />
        ) : (
          <div className="w-full h-full flex items-center justify-center text-slate-400">
            {isEquipment ? <Camera className="w-12 h-12" /> : <DoorOpen className="w-12 h-12" />}
          </div>
        )}
        
        <div className={`absolute top-4 right-4 px-3 py-1 rounded-full text-[10px] font-bold text-white shadow-lg ${statusColors[status]}`}>
          {status.toUpperCase()}
        </div>
      </div>

      <div className="p-6 flex-1 flex flex-col">
        <div className="flex justify-between items-start mb-2">
          <span className="text-[10px] font-bold text-primary px-2.5 py-1 bg-purple-50 rounded-lg uppercase tracking-widest">
            {isEquipment ? (listing.sub_category || 'Equipment') : 'Studio'}
          </span>
          <div className="relative">
            <button 
              onClick={() => setShowOptions(!showOptions)}
              className="p-1.5 hover:bg-slate-50 rounded-lg text-slate-400 transition-colors"
            >
              <MoreVertical className="w-4 h-4" />
            </button>
            {showOptions && (
              <>
                <div 
                  className="fixed inset-0 z-10" 
                  onClick={() => setShowOptions(false)}
                />
                <div className="absolute right-0 mt-2 w-48 bg-white rounded-2xl shadow-2xl border border-slate-100 py-2 z-20">
                  <button onClick={() => { onView(); setShowOptions(false); }} className="w-full flex items-center gap-3 px-4 py-2 text-sm text-slate-600 hover:bg-slate-50">
                    <Eye className="w-4 h-4" /> View Details
                  </button>
                  <button onClick={() => { onEdit(); setShowOptions(false); }} className="w-full flex items-center gap-3 px-4 py-2 text-sm text-slate-600 hover:bg-slate-50">
                    <Edit className="w-4 h-4" /> Edit Listing
                  </button>
                  <div className="h-px bg-slate-100 my-1" />
                  <button onClick={() => { onDelete(); setShowOptions(false); }} className="w-full flex items-center gap-3 px-4 py-2 text-sm text-rose-500 hover:bg-rose-50">
                    <Trash2 className="w-4 h-4" /> Delete Listing
                  </button>
                </div>
              </>
            )}
          </div>
        </div>

        <h4 className="font-bold text-slate-800 text-lg line-clamp-2 leading-tight min-h-[3.5rem] mb-4">
          {listing.listing_title}
        </h4>

        <div className="mt-auto space-y-2">
          <div className="flex justify-between items-center text-xs font-medium">
            <span className="text-slate-400 italic">Price</span>
            <span className="text-slate-900 font-bold">₹{listing.price_per_hour}/hr</span>
          </div>
          <div className="flex justify-between items-center text-xs font-medium">
            <span className="text-slate-400 italic">Bookings</span>
            <span className="text-slate-900 font-bold">{listing.total_bookings || 0}</span>
          </div>
        </div>

        <div className="mt-6 pt-6 border-t border-slate-50 flex gap-2">
          <button 
            onClick={onEdit}
            className="flex-1 bg-white border border-slate-200 text-slate-600 font-bold text-xs py-2.5 rounded-xl hover:border-primary hover:text-primary transition-all"
          >
            Edit
          </button>
          <button 
            onClick={onView}
            className="flex-1 bg-slate-900 text-white font-bold text-xs py-2.5 rounded-xl hover:bg-slate-800 transition-all shadow-md"
          >
            View
          </button>
        </div>
      </div>
    </div>
  );
}
