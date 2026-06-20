import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../../supabase';
import { 
  LayoutDashboard, 
  Package, 
  Calendar, 
  CreditCard, 
  Settings, 
  LogOut, 
  ChevronDown,
  TrendingUp,
  TrendingDown,
  CalendarDays,
  Percent,
  Star,
  Plus,
  Tag,
  Search,
  MoreVertical,
  DollarSign,
  BookmarkPlus,
  AlertTriangle,
  Loader2
} from 'lucide-react';
import ListingsPage from './ListingsPage';

export default function VendorDashboard() {
  const navigate = useNavigate();
  const [vendor, setVendor] = useState(null);
  const [isLoading, setIsLoading] = useState(true);
  const [selectedNav, setSelectedNav] = useState('Dashboard');

  useEffect(() => {
    loadVendorData();
  }, []);

  async function loadVendorData() {
    try {
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) {
        navigate('/');
        return;
      }

      const { data, error } = await supabase
        .from('vendors')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

      if (data) {
        setVendor(data);
      }
    } catch (error) {
      console.error("Error loading vendor:", error);
    } finally {
      setIsLoading(false);
    }
  }

  async function handleLogout() {
    await supabase.auth.signOut();
    navigate('/');
  }

  if (isLoading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-slate-50">
        <Loader2 className="w-10 h-10 animate-spin text-primary" />
      </div>
    );
  }

  const navItems = [
    { icon: LayoutDashboard, label: 'Dashboard' },
    { icon: Package, label: 'Listings' },
    { icon: Calendar, label: 'Bookings' },
    { icon: CreditCard, label: 'Payments' },
    { icon: Settings, label: 'Account Settings' },
  ];

  return (
    <div className="flex h-screen bg-slate-50 font-sans text-slate-900 overflow-hidden">
      {/* Sidebar */}
      <aside className="w-64 bg-white border-r border-slate-200 flex flex-col shrink-0">
        <div className="p-6">
          <h1 className="text-xl font-bold text-primary tracking-tight">Z01 Vendor Portal</h1>
        </div>
        
        <nav className="flex-1 px-3 space-y-1">
          {navItems.map((item) => (
            <button
              key={item.label}
              onClick={() => setSelectedNav(item.label)}
              className={`w-full flex items-center gap-3 px-4 py-3 rounded-xl text-sm font-semibold transition-all ${
                selectedNav === item.label 
                ? 'bg-primary text-white shadow-lg shadow-primary/20' 
                : 'text-slate-600 hover:bg-slate-50'
              }`}
            >
              <item.icon className={`w-5 h-5 ${selectedNav === item.label ? 'text-white' : 'text-slate-400'}`} />
              {item.label}
            </button>
          ))}
        </nav>

        <div className="p-4 border-t border-slate-100">
          <button 
            onClick={handleLogout}
            className="w-full flex items-center gap-3 px-4 py-3 rounded-xl text-sm font-semibold text-slate-400 hover:text-red-500 hover:bg-red-50 transition-all"
          >
            <LogOut className="w-5 h-5" />
            Logout
          </button>
        </div>
      </aside>

      {/* Main Content Area */}
      <main className="flex-1 overflow-y-auto overflow-x-hidden">
        {selectedNav === 'Listings' ? (
          <ListingsPage />
        ) : (
          <DashboardContent vendor={vendor} setSelectedNav={setSelectedNav} />
        )}
      </main>
    </div>
  );
}

function DashboardContent({ vendor, setSelectedNav }) {
  return (
    <div className="p-8 md:p-12 max-w-7xl mx-auto w-full">
      {/* Header */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-6 mb-10">
        <div>
          <h2 className="text-3xl font-bold tracking-tight text-slate-900">
            Welcome back, {vendor?.contact_person?.split(' ')[0] || 'Vendor'}!
          </h2>
          <p className="text-slate-500 mt-1 font-medium italic">
            Here's what's happening with your business today
          </p>
        </div>
        
        <button className="flex items-center gap-2 px-4 py-2.5 bg-white border border-slate-200 rounded-xl text-sm font-bold text-slate-700 shadow-sm hover:border-primary transition-colors">
          Today
          <ChevronDown className="w-4 h-4 text-slate-400" />
        </button>
      </div>

      {/* Stats Overview */}
      <section className="mb-12">
        <h3 className="text-lg font-bold text-slate-800 mb-6">Performance Overview</h3>
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 xl:grid-cols-5 gap-4">
          <StatCard value="18" label="Active Bookings" change="+3" icon={CalendarDays} color="text-primary" bg="bg-purple-50" />
          <StatCard value="2.4%" label="Cancellation Rate" change="-0.8%" icon={Percent} color="text-orange-500" bg="bg-orange-50" />
          <StatCard value="4.8" label="Average Rating" change="+0.2" icon={Star} color="text-amber-500" bg="bg-amber-50" />
          <StatCard value="68%" label="Conversion Rate" change="+5%" icon={TrendingUp} color="text-emerald-500" bg="bg-emerald-50" />
          
          <div className="bg-white border border-slate-100 p-6 rounded-2xl shadow-sm">
            <h4 className="text-xs font-bold text-slate-400 uppercase tracking-wider mb-4">Quick Actions</h4>
            <div className="space-y-3">
              <button onClick={() => setSelectedNav('Listings')} className="flex items-center gap-2 text-primary font-bold text-sm hover:underline">
                <Plus className="w-4 h-4" />
                Create Listing
              </button>
              <button className="flex items-center gap-2 text-primary font-bold text-sm hover:underline">
                <Tag className="w-4 h-4" />
                Create Promo
              </button>
            </div>
          </div>
        </div>
      </section>

      {/* Recent Activity */}
      <div className="grid grid-cols-1 lg:grid-cols-5 gap-8">
        <div className="lg:col-span-3">
          <div className="bg-white border border-slate-200 rounded-2xl shadow-sm overflow-hidden">
            <div className="p-6 border-b border-slate-100 flex justify-between items-center">
              <div>
                <h4 className="font-bold text-slate-800">Recent Bookings</h4>
                <p className="text-xs text-slate-400 font-medium">Latest booking requests and confirmations</p>
              </div>
              <button className="text-primary font-bold text-sm hover:underline">View All</button>
            </div>
            <div className="divide-y divide-slate-50">
              <BookingRow id="BK-1234" status="Confirmed" detail="John Smith • Studio A" date="Jan 8, 2026" amount="₹850" />
              <BookingRow id="BK-1235" status="Pending" detail="Sarah Johnson • Camera Kit Pro" date="Jan 9, 2026" amount="₹1,200" />
              <BookingRow id="BK-1236" status="Confirmed" detail="Mike Davis • Studio B" date="Jan 10, 2026" amount="₹850" />
              <BookingRow id="BK-1237" status="Tentative" detail="Emma Wilson • Lighting Package" date="Jan 11, 2026" amount="₹450" />
            </div>
          </div>
        </div>

        <div className="lg:col-span-2">
          <div className="bg-white border border-slate-200 rounded-2xl shadow-sm p-6 overflow-hidden">
            <div className="mb-6">
              <h4 className="font-bold text-slate-800">Notifications</h4>
              <p className="text-xs text-slate-400 font-medium italic">Recent updates regarding your account</p>
            </div>
            <div className="space-y-5">
              <NotifItem icon={DollarSign} color="text-emerald-500" bg="bg-emerald-50" title="Pending Payout" desc="₹4,250 ready for withdrawal" />
              <NotifItem icon={BookmarkPlus} color="text-blue-500" bg="bg-blue-50" title="New Booking Inquiry" desc="3 new requests awaiting review" />
              <NotifItem icon={AlertTriangle} color="text-rose-500" bg="bg-rose-50" title="Verification Alert" desc="Update bank details required" />
              <NotifItem icon={Star} color="text-amber-500" bg="bg-amber-50" title="New Review" desc="You received a 5-star review from Alex" />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

function StatCard({ value, label, change, icon: Icon, color, bg }) {
  const isPositive = !change.startsWith('-');
  return (
    <div className="bg-white border border-slate-100 p-6 rounded-2xl shadow-sm flex flex-col justify-between hover:shadow-md transition-shadow">
      <div className="flex justify-between items-start">
        <div className={`p-2 rounded-xl ${bg} ${color}`}>
          <Icon className="w-5 h-5" />
        </div>
        <div className={`flex items-center gap-1 text-[11px] font-bold ${isPositive ? 'text-emerald-600' : 'text-rose-600'}`}>
          {isPositive ? <TrendingUp className="w-3 h-3" /> : <TrendingDown className="w-3 h-3" />}
          {change}
        </div>
      </div>
      <div className="mt-4">
        <p className="text-2xl font-bold text-slate-900 leading-none">{value}</p>
        <p className="text-xs font-semibold text-slate-400 mt-1">{label}</p>
      </div>
    </div>
  );
}

function BookingRow({ id, status, detail, date, amount }) {
  const statusConfig = {
    Confirmed: 'bg-emerald-500',
    Pending: 'bg-orange-500',
    Tentative: 'bg-blue-500',
  };
  return (
    <div className="p-6 flex items-center justify-between hover:bg-slate-50 transition-colors group">
      <div className="flex gap-4 items-center">
        <div className="w-10 h-10 rounded-xl bg-slate-100 flex items-center justify-center text-xs font-bold text-slate-500">
          {id.split('-')[1]}
        </div>
        <div>
          <div className="flex items-center gap-2 mb-0.5">
            <span className="text-sm font-bold text-slate-800">{id}</span>
            <span className={`px-2 py-0.5 rounded text-[10px] font-bold text-white ${statusConfig[status] || 'bg-slate-400'}`}>
              {status}
            </span>
          </div>
          <p className="text-xs text-slate-500 font-medium">{detail}</p>
          <p className="text-[10px] text-slate-400 mt-1 tracking-wider uppercase font-bold">{date}</p>
        </div>
      </div>
      <div className="text-right">
        <p className="text-sm font-bold text-slate-800">{amount}</p>
        <button className="text-xs font-bold text-primary group-hover:underline">View</button>
      </div>
    </div>
  );
}

function NotifItem({ icon: Icon, color, bg, title, desc }) {
  return (
    <div className="flex items-start gap-4 p-3 rounded-xl hover:bg-slate-50 transition-colors cursor-pointer">
      <div className={`p-2.5 rounded-xl shrink-0 ${bg} ${color}`}>
        <Icon className="w-5 h-5" />
      </div>
      <div>
        <h5 className="text-sm font-bold text-slate-800 leading-tight">{title}</h5>
        <p className="text-xs text-slate-500 mt-1 font-medium italic">{desc}</p>
      </div>
    </div>
  );
}
