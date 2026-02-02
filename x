import React, { useEffect, useMemo, useState } from 'react';

// ===== CONFIG =====
const API_BASE = "https://YOUR_BACKEND_URL";
const RECAPTCHA_SITE_KEY = "YOUR_RECAPTCHA_SITE_KEY";
const CLOUDINARY_UPLOAD_PRESET = "YOUR_UPLOAD_PRESET";
const CLOUDINARY_CLOUD = "YOUR_CLOUD_NAME";

export default function CarbnbFinalBoss() {
  const [token] = useState(localStorage.getItem('token') || '');
  const [view, setView] = useState('home'); // home | post | profile | admin

  const [listings, setListings] = useState([]);
  const [users, setUsers] = useState([]); // admin
  const [bookings, setBookings] = useState([]); // admin

  const [search, setSearch] = useState('');
  const [filterLocation, setFilterLocation] = useState('');

  const [form, setForm] = useState({ title: '', price: '', location: '', image: '', description: '' });
  const [bookingDates, setBookingDates] = useState({ start: '', end: '' });
  const [review, setReview] = useState({ text: '', rating: 5 });

  // ===== Fetch Core Data =====
  const fetchListings = async () => {
    const res = await fetch(`${API_BASE}/listings`);
    setListings(await res.json());
  };

  const fetchAdmin = async () => {
    const h = { Authorization: `Bearer ${token}` };
    const [u, b] = await Promise.all([
      fetch(`${API_BASE}/admin/users`, { headers: h }),
      fetch(`${API_BASE}/admin/bookings`, { headers: h })
    ]);
    setUsers(await u.json());
    setBookings(await b.json());
  };

  useEffect(() => { fetchListings(); }, []);
  useEffect(() => { if (view === 'admin') fetchAdmin(); }, [view]);

  // ===== Search & Filter =====
  const filteredListings = useMemo(() => {
    return listings.filter(l =>
      l.title.toLowerCase().includes(search.toLowerCase()) &&
      l.location.toLowerCase().includes(filterLocation.toLowerCase())
    );
  }, [listings, search, filterLocation]);

  // ===== Cloudinary Upload =====
  const uploadImage = async (file) => {
    const data = new FormData();
    data.append('file', file);
    data.append('upload_preset', CLOUDINARY_UPLOAD_PRESET);

    const res = await fetch(`https://api.cloudinary.com/v1_1/${CLOUDINARY_CLOUD}/image/upload`, {
      method: 'POST', body: data
    });

    const json = await res.json();
    setForm(prev => ({ ...prev, image: json.secure_url }));
  };

  // ===== Post Listing =====
  const addListing = async () => {
    const recaptchaToken = await window.grecaptcha.execute(RECAPTCHA_SITE_KEY, { action: 'submit' });

    await fetch(`${API_BASE}/add-listing`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify({ ...form, recaptchaToken })
    });

    setForm({ title: '', price: '', location: '', image: '', description: '' });
    fetchListings();
    setView('home');
  };

  // ===== Booking + Stripe =====
  const bookNow = async (id, price) => {
    const res = await fetch(`${API_BASE}/create-checkout/${id}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify({ ...bookingDates, price })
    });
    const data = await res.json();
    window.location.href = data.url;
  };

  // ===== Reviews =====
  const submitReview = async (listingId) => {
    await fetch(`${API_BASE}/review/${listingId}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify(review)
    });
    alert('Review added');
  };

  return (
    <div className="min-h-screen bg-gray-100 p-6">
      <script src={`https://www.google.com/recaptcha/api.js?render=${RECAPTCHA_SITE_KEY}`}></script>

      <h1 className="text-3xl font-bold text-center mb-4">Carbnb FINAL BOSS</h1>

      {/* NAV */}
      <div className="flex gap-2 justify-center mb-6 flex-wrap">
        {['home','post','profile','admin'].map(v => (
          <button key={v} onClick={() => setView(v)} className="px-3 py-1 bg-black text-white rounded capitalize">{v}</button>
        ))}
      </div>

      {/* SEARCH */}
      {view === 'home' && (
        <div className="bg-white p-4 rounded-2xl shadow mb-4 flex gap-2">
          <input placeholder="Search title" className="border p-2 flex-1" onChange={e => setSearch(e.target.value)} />
          <input placeholder="Filter location" className="border p-2 flex-1" onChange={e => setFilterLocation(e.target.value)} />
        </div>
      )}

      {/* POST */}
      {view === 'post' && (
        <div className="bg-white p-4 rounded-2xl shadow mb-6">
          <h2 className="text-xl font-semibold mb-4">Create Listing</h2>
          <input className="border p-2 w-full mb-2" placeholder="Title" onChange={e => setForm({ ...form, title: e.target.value })} />
          <input className="border p-2 w-full mb-2" placeholder="Price" onChange={e => setForm({ ...form, price: e.target.value })} />
          <input className="border p-2 w-full mb-2" placeholder="Location" onChange={e => setForm({ ...form, location: e.target.value })} />
          <input type="file" className="border p-2 w-full mb-2" onChange={e => uploadImage(e.target.files[0])} />
          <textarea className="border p-2 w-full mb-2" placeholder="Description" onChange={e => setForm({ ...form, description: e.target.value })} />
          <button onClick={addListing} className="bg-black text-white px-4 py-2 rounded">Post</button>
        </div>
      )}

      {/* HOME LIST */}
      {view === 'home' && (
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          {filteredListings.map(item => (
            <div key={item._id} className="bg-white p-4 rounded-2xl shadow">
              <img src={item.image} alt="" className="w-full h-40 object-cover rounded mb-2" />
              <h3 className="font-bold">{item.title}</h3>
              <p>{item.location}</p>
              <p className="font-semibold">₱ {item.price}</p>

              <div className="mt-2">
                <input type="date" className="border p-1 mr-2" onChange={e => setBookingDates({ ...bookingDates, start: e.target.value })} />
                <input type="date" className="border p-1" onChange={e => setBookingDates({ ...bookingDates, end: e.target.value })} />
              </div>

              <button onClick={() => bookNow(item._id, item.price)} className="bg-green-600 text-white px-3 py-1 mt-2 rounded">Book & Pay</button>

              {/* Review */}
              <div className="mt-3">
                <textarea className="border p-1 w-full" placeholder="Write review" onChange={e => setReview({ ...review, text: e.target.value })} />
                <select className="border p-1 w-full mt-1" onChange={e => setReview({ ...review, rating: e.target.value })}>
                  {[5,4,3,2,1].map(r => <option key={r}>{r}</option>)}
                </select>
                <button onClick={() => submitReview(item._id)} className="bg-blue-600 text-white px-2 py-1 mt-1 rounded">Submit Review</button>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* PROFILE */}
      {view === 'profile' && (
        <div className="bg-white p-4 rounded-2xl shadow">
          <h2 className="text-xl font-semibold mb-2">My Profile</h2>
          <p>Here you can later show user info, their listings, and bookings.</p>
        </div>
      )}

      {/* ADMIN */}
      {view === 'admin' && (
        <div className="space-y-6">
          <div className="bg-white p-4 rounded-2xl shadow">
            <h2 className="text-xl font-semibold mb-2">All Users</h2>
            {users.map(u => <p key={u._id}>{u.email}</p>)}
          </div>

          <div className="bg-white p-4 rounded-2xl shadow">
            <h2 className="text-xl font-semibold mb-2">All Bookings</h2>
            {bookings.map(b => (
              <p key={b._id}>{b.listingId} | {b.start} → {b.end}</p>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
