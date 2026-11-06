import React, { useEffect, useState, useCallback } from 'react';
import { 
  Search, ShieldAlert, CheckCircle2, Edit2, Ban, ShieldCheck, UserPlus, 
  Trash2, Mail, GraduationCap, Users, Scan, RefreshCw, 
  ChevronLeft, ChevronRight, ChevronsLeft, ChevronsRight, Loader2 
} from 'lucide-react';
import { adminApi } from '../../services/api';
import Modal from '../../components/Modal';
import { Toast, ThemedAlert } from '../../utils/alert';

export default function UserManagement() {
  const [users, setUsers] = useState<any[]>([]);
  const [pagination, setPagination] = useState({
    total: 0,
    page: 1,
    limit: 10,
    totalPages: 1,
    hasPrev: false,
    hasNext: false
  });
  const [page, setPage] = useState(1);
  const [limit, setLimit] = useState(10);
  const [searchQuery, setSearchQuery] = useState('');
  const [debouncedSearch, setDebouncedSearch] = useState('');
  const [activeTab, setActiveTab] = useState<'STUDENT' | 'ADMIN'>('STUDENT');
  const [isLoading, setIsLoading] = useState(false);
  
  const userStr = localStorage.getItem('user');
  const loggedInUser = userStr ? JSON.parse(userStr) : null;
  const isSuperAdmin = loggedInUser?.role === 'SUPERADMIN';

  // Create Modals
  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [newUser, setNewUser] = useState({ name: '', email: '', phoneNumber: '', password: '' });
  const [isCreating, setIsCreating] = useState(false);
  
  // Revoke Modal
  const [isConfirmModalOpen, setIsConfirmModalOpen] = useState(false);
  const [userToRevoke, setUserToRevoke] = useState<string | null>(null);
  
  // Edit Modal
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [selectedUser, setSelectedUser] = useState<any>(null);
  const [isPremiumToggle, setIsPremiumToggle] = useState(false);
  const [isBlockedToggle, setIsBlockedToggle] = useState(false);
  const [premiumExpiryDate, setPremiumExpiryDate] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [editEmail, setEditEmail] = useState('');
  
  // Reactivate Subscription Modal
  const [isReactivateModalOpen, setIsReactivateModalOpen] = useState(false);
  const [selectedSubscription, setSelectedSubscription] = useState<any>(null);
  const [reactivationDays, setReactivationDays] = useState(30);
  const [reactivationNotes, setReactivationNotes] = useState('');
  const [isReactivating, setIsReactivating] = useState(false);
  
  const [programs, setPrograms] = useState<any[]>([]);
  const [selectedProgramIds, setSelectedProgramIds] = useState<string[]>([]);

  // Debounce search input
  useEffect(() => {
    const timer = setTimeout(() => {
      setDebouncedSearch(searchQuery);
      setPage(1);
    }, 350);
    return () => clearTimeout(timer);
  }, [searchQuery]);

  // Load programs once for editing subscriptions
  useEffect(() => {
    adminApi.getContent().then(res => setPrograms(res)).catch(() => {});
  }, []);

  // Fetch users via AJAX whenever page, limit, debouncedSearch, or activeTab changes
  useEffect(() => {
    fetchUsers();
  }, [page, limit, debouncedSearch, activeTab]);

  const fetchUsers = async () => {
    setIsLoading(true);
    try {
      const res = await adminApi.getUsers({
        page,
        limit,
        search: debouncedSearch,
        role: activeTab
      });

      if (res && res.users && res.pagination) {
        setUsers(res.users);
        setPagination(res.pagination);
      } else if (Array.isArray(res)) {
        setUsers(res);
        setPagination({
          total: res.length,
          page: 1,
          limit: res.length || 10,
          totalPages: 1,
          hasPrev: false,
          hasNext: false
        });
      }
    } catch (err) {
      console.error('Failed to load users', err);
      Toast.fire({ icon: 'error', title: 'Failed to load users' });
    } finally {
      setIsLoading(false);
    }
  };

  const handleCreateUser = async () => {
    if (!newUser.email || !newUser.password) {
      Toast.fire({ icon: 'error', title: "Email and password are required" });
      return;
    }
    setIsCreating(true);
    try {
      if (activeTab === 'ADMIN') {
        await adminApi.createAdmin(newUser);
      } else {
        await adminApi.createStudent(newUser);
      }
      setIsAddModalOpen(false);
      setNewUser({ name: '', email: '', phoneNumber: '', password: '' });
      fetchUsers();
    } catch (err: any) {
      Toast.fire({ icon: 'error', title: err.response?.data?.error || "Failed to create user." });
    } finally {
      setIsCreating(false);
    }
  };

  const handleDeleteUser = async (id: string) => {
    ThemedAlert.fire({
      title: "Delete User?",
      text: "Are you sure you want to permanently delete this user?",
      icon: "warning",
      showCancelButton: true,
      confirmButtonText: "Yes, delete",
      cancelButtonText: "Cancel"
    }).then(async (result) => {
      if (result.isConfirmed) {
        try {
          await adminApi.deleteUser(id);
          fetchUsers();
          Toast.fire({ icon: 'success', title: "User deleted" });
        } catch (err) {
          Toast.fire({ icon: 'error', title: "Failed to delete user." });
        }
      }
    });
  };

  const confirmRevocation = (userId: string) => {
    setUserToRevoke(userId);
    setIsConfirmModalOpen(true);
  };

  const handleRevokeDevice = async () => {
    if (!userToRevoke) return;
    try {
      await adminApi.revokeDevice(userToRevoke);
      setIsConfirmModalOpen(false);
      setUserToRevoke(null);
      fetchUsers();
      Toast.fire({ icon: 'success', title: "Device revoked successfully" });
    } catch (err) {
      Toast.fire({ icon: 'error', title: "Failed to revoke device." });
    }
  };

  const openEditModal = (user: any) => {
    setSelectedUser(user);
    setIsPremiumToggle(user.isPremium);
    setIsBlockedToggle(user.isBlocked || false);
    setNewPassword(''); // Reset password input
    setEditEmail(user.email || '');
    
    // Format date for datetime-local input
    if (user.premiumExpiry) {
      const d = new Date(user.premiumExpiry);
      const tzoffset = (new Date()).getTimezoneOffset() * 60000;
      const localISOTime = (new Date(d.getTime() - tzoffset)).toISOString().slice(0, 16);
      setPremiumExpiryDate(localISOTime);
    } else {
      setPremiumExpiryDate('');
    }
    if (user.programSubscriptions) {
      setSelectedProgramIds(user.programSubscriptions.filter((s: any) => s.status === 'ACTIVE').map((s: any) => s.programId));
    } else {
      setSelectedProgramIds([]);
    }
    
    setIsEditModalOpen(true);
  };

  const handleSaveUser = async () => {
    try {
      await adminApi.updateUser(selectedUser.id, { 
        email: editEmail,
        isPremium: isPremiumToggle, 
        isBlocked: isBlockedToggle,
        premiumExpiry: premiumExpiryDate || null,
        password: newPassword,
        programIds: selectedProgramIds
      });
      setIsEditModalOpen(false);
      setSelectedUser(null);
      fetchUsers();
      Toast.fire({ icon: 'success', title: "User updated successfully" });
    } catch (err) {
      Toast.fire({ icon: 'error', title: "Failed to update user." });
    }
  };

  const handleReactivate = async () => {
    if (!selectedUser || !selectedSubscription) return;
    setIsReactivating(true);
    try {
      await adminApi.reactivateSubscription(selectedUser.id, {
        subscriptionId: selectedSubscription.id,
        reactivationDays,
        notes: reactivationNotes
      });
      setIsReactivateModalOpen(false);
      setReactivationDays(30);
      setReactivationNotes('');
      fetchUsers();
      Toast.fire({ icon: 'success', title: "Subscription reactivated" });
      
      // Update the selectedUser state so the edit modal refreshes its data
      const updatedUser = await adminApi.getUserById(selectedUser.id);
      if (updatedUser) setSelectedUser(updatedUser);
      
    } catch (err) {
      Toast.fire({ icon: 'error', title: "Failed to reactivate subscription." });
    } finally {
      setIsReactivating(false);
    }
  };

  const renderPagination = () => {
    const { total, page: currentPage, totalPages, limit: currentLimit, hasPrev, hasNext } = pagination;
    if (total === 0) return null;

    const startIdx = (currentPage - 1) * currentLimit + 1;
    const endIdx = Math.min(currentPage * currentLimit, total);

    const getPageNumbers = () => {
      const pages: (number | string)[] = [];
      const delta = 1;
      const left = Math.max(1, currentPage - delta);
      const right = Math.min(totalPages, currentPage + delta);

      if (left > 1) {
        pages.push(1);
        if (left > 2) pages.push('...');
      }

      for (let i = left; i <= right; i++) {
        pages.push(i);
      }

      if (right < totalPages) {
        if (right < totalPages - 1) pages.push('...');
        pages.push(totalPages);
      }

      return pages;
    };

    return (
      <div className="flex flex-col sm:flex-row items-center justify-between gap-4 p-4 md:px-6 md:py-4 bg-gray-50/90 border-t border-brand-border">
        {/* Left: Range and Limit Selector */}
        <div className="flex flex-wrap items-center gap-3 text-xs text-gray-500 font-medium">
          <span>
            Showing <strong className="text-brand-secondary font-bold">{startIdx}</strong> to{' '}
            <strong className="text-brand-secondary font-bold">{endIdx}</strong> of{' '}
            <strong className="text-brand-secondary font-bold">{total}</strong> users
          </span>
          <div className="flex items-center gap-1.5 pl-2 border-l border-gray-200">
            <span>Per page:</span>
            <select
              value={limit}
              onChange={(e) => {
                setLimit(Number(e.target.value));
                setPage(1);
              }}
              className="bg-white border border-brand-border rounded-lg px-2.5 py-1 text-xs text-brand-secondary font-semibold focus:outline-none focus:border-brand-primary"
            >
              <option value={10}>10</option>
              <option value={25}>25</option>
              <option value={50}>50</option>
              <option value={100}>100</option>
            </select>
          </div>
        </div>

        {/* Right: Page Buttons */}
        <div className="flex items-center gap-1">
          <button
            onClick={() => setPage(1)}
            disabled={!hasPrev || isLoading}
            className="p-1.5 rounded-lg border border-brand-border bg-white text-gray-600 hover:bg-gray-100 disabled:opacity-30 disabled:hover:bg-white transition-colors cursor-pointer disabled:cursor-not-allowed"
            title="First Page"
          >
            <ChevronsLeft className="w-4 h-4" />
          </button>

          <button
            onClick={() => setPage((p) => Math.max(1, p - 1))}
            disabled={!hasPrev || isLoading}
            className="p-1.5 rounded-lg border border-brand-border bg-white text-gray-600 hover:bg-gray-100 disabled:opacity-30 disabled:hover:bg-white transition-colors cursor-pointer disabled:cursor-not-allowed"
            title="Previous Page"
          >
            <ChevronLeft className="w-4 h-4" />
          </button>

          <div className="flex items-center gap-1 px-1">
            {getPageNumbers().map((p, idx) =>
              typeof p === 'number' ? (
                <button
                  key={idx}
                  onClick={() => setPage(p)}
                  disabled={isLoading}
                  className={`min-w-[32px] h-8 px-2 rounded-lg text-xs font-bold transition-all cursor-pointer ${
                    p === currentPage
                      ? 'bg-brand-primary text-white shadow-sm'
                      : 'bg-white border border-brand-border text-brand-secondary hover:bg-gray-100'
                  }`}
                >
                  {p}
                </button>
              ) : (
                <span key={idx} className="px-1 text-gray-400 text-xs">
                  {p}
                </span>
              )
            )}
          </div>

          <button
            onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
            disabled={!hasNext || isLoading}
            className="p-1.5 rounded-lg border border-brand-border bg-white text-gray-600 hover:bg-gray-100 disabled:opacity-30 disabled:hover:bg-white transition-colors cursor-pointer disabled:cursor-not-allowed"
            title="Next Page"
          >
            <ChevronRight className="w-4 h-4" />
          </button>

          <button
            onClick={() => setPage(totalPages)}
            disabled={!hasNext || isLoading}
            className="p-1.5 rounded-lg border border-brand-border bg-white text-gray-600 hover:bg-gray-100 disabled:opacity-30 disabled:hover:bg-white transition-colors cursor-pointer disabled:cursor-not-allowed"
            title="Last Page"
          >
            <ChevronsRight className="w-4 h-4" />
          </button>
        </div>
      </div>
    );
  };

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      <div className="flex justify-between items-end mb-6">
        <div>
          <h1 className="text-2xl md:text-3xl font-bold text-brand-secondary mb-2">User Management</h1>
          <p className="text-sm md:text-base text-gray-500">View registered users and manage admins.</p>
        </div>
        <div className="hidden md:flex gap-4">
          <button 
            onClick={() => setIsAddModalOpen(true)}
            className="bg-brand-primary hover:bg-[#d0e52b] text-white px-5 py-2.5 rounded-xl font-bold flex items-center gap-2 transition-colors cursor-pointer"
          >
            <UserPlus className="w-5 h-5" />
            Add {activeTab === 'STUDENT' ? 'User' : 'Admin'}
          </button>
        </div>
      </div>

      {/* Mobile Floating Action Button (FAB) */}
      <button
        onClick={() => setIsAddModalOpen(true)}
        className="md:hidden fixed bottom-6 right-6 w-14 h-14 bg-brand-primary text-[#111111] rounded-full flex items-center justify-center shadow-[0_0_20px_rgba(226,248,53,0.4)] z-40 hover:scale-105 active:scale-95 transition-transform cursor-pointer"
      >
        <UserPlus className="w-6 h-6" />
      </button>

      {/* Tabs */}
      <div className="flex gap-2 border-b border-brand-border pb-4 overflow-x-auto hide-scrollbar -mx-4 px-4 md:mx-0 md:px-0">
        <button 
          onClick={() => { setActiveTab('STUDENT'); setPage(1); }}
          className={`whitespace-nowrap px-6 py-2.5 rounded-xl font-bold flex items-center gap-2 transition-colors cursor-pointer ${
            activeTab === 'STUDENT' ? 'bg-brand-primary text-white shadow-sm' : 'text-gray-500 hover:text-brand-secondary hover:bg-brand-light bg-white'
          }`}
        >
          <Users className="w-4 h-4" /> Users
        </button>
        {isSuperAdmin && (
          <button 
            onClick={() => { setActiveTab('ADMIN'); setPage(1); }}
            className={`whitespace-nowrap px-6 py-2.5 rounded-xl font-bold flex items-center gap-2 transition-colors cursor-pointer ${
              activeTab === 'ADMIN' ? 'bg-brand-primary text-white shadow-sm' : 'text-gray-500 hover:text-brand-secondary hover:bg-brand-light bg-white'
            }`}
          >
            <ShieldCheck className="w-4 h-4" /> Admins
          </button>
        )}
      </div>

      <div className="bg-white md:border border-brand-border rounded-2xl md:overflow-hidden md:shadow-xl -mx-4 md:mx-0">
        {/* Sticky Search Header */}
        <div className="sticky top-16 md:top-0 z-20 p-4 md:p-6 border-b border-brand-border flex flex-col md:flex-row md:justify-between md:items-center bg-gray-50/90 backdrop-blur-md gap-4">
          <div className="relative w-full md:w-96">
            <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-500" />
            <input 
              type="text" 
              placeholder="Search by ID, email, phone, or name..." 
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="w-full pl-12 pr-10 py-3.5 bg-white border border-brand-border rounded-xl text-brand-secondary text-base focus:outline-none focus:ring-2 focus:ring-[#E2F835]/50 transition-all"
            />
            {isLoading && (
              <Loader2 className="absolute right-4 top-1/2 -translate-y-1/2 w-4 h-4 text-brand-primary animate-spin" />
            )}
          </div>
          <button className="hidden md:block px-4 py-2 bg-brand-light hover:bg-gray-200 border border-brand-border rounded-xl text-sm font-medium transition-all text-brand-secondary">
            Export CSV
          </button>
        </div>
        
        {/* Desktop Table View */}
        <div className="hidden md:block overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead className="bg-gray-50 text-gray-500 text-sm border-b border-brand-border">
              <tr>
                <th className="px-6 py-4 font-medium whitespace-nowrap">Identifier</th>
                <th className="px-6 py-4 font-medium whitespace-nowrap">Status</th>
                {activeTab === 'STUDENT' && (
                  <>
                    <th className="px-6 py-4 font-medium whitespace-nowrap">Subscription</th>
                    <th className="px-6 py-4 font-medium whitespace-nowrap">Hardware Binding</th>
                  </>
                )}
                <th className="px-6 py-4 font-medium text-right whitespace-nowrap">Actions</th>
              </tr>
            </thead>
            <tbody className={`divide-y divide-brand-border text-sm transition-opacity duration-200 ${isLoading ? 'opacity-60' : 'opacity-100'}`}>
              {users.length === 0 ? (
                <tr>
                  <td colSpan={5} className="px-6 py-12 text-center text-gray-500">
                    <div className="flex flex-col items-center justify-center">
                      {isLoading ? (
                        <>
                          <Loader2 className="w-8 h-8 mb-4 text-brand-primary animate-spin" />
                          <p>Loading {activeTab === 'STUDENT' ? 'users' : 'admins'}...</p>
                        </>
                      ) : (
                        <>
                          <Search className="w-8 h-8 mb-4 opacity-20" />
                          <p>No {activeTab === 'STUDENT' ? 'users' : 'admins'} found matching your criteria.</p>
                        </>
                      )}
                    </div>
                  </td>
                </tr>
              ) : null}

              {users.map(user => {
                const hasDevice = user.devices && user.devices.length > 0;
                return (
                  <tr key={user.id} className="hover:bg-brand-light transition-colors group">
                    <td className="px-6 py-4">
                      <div className="flex items-center gap-3">
                        <div className="w-10 h-10 rounded-full bg-brand-blue-light flex items-center justify-center border border-brand-border">
                          <span className="font-bold text-brand-primary">
                            {user.email ? user.email.charAt(0).toUpperCase() : (user.phoneNumber ? user.phoneNumber.substring(user.phoneNumber.length - 2) : 'U')}
                          </span>
                        </div>
                        <div>
                          <p className="text-brand-secondary font-medium">{user.email || user.phoneNumber || 'No Contact'}</p>
                          <p className="text-gray-500 text-xs font-mono">ID: {user.id.substring(0,8)}...</p>
                        </div>
                      </div>
                    </td>
                    <td className="px-6 py-4">
                      {user.isBlocked ? (
                        <span className="inline-flex items-center gap-1.5 text-red-400 bg-red-500/10 px-3 py-1 rounded-full text-xs font-bold border border-red-500/20">
                          <Ban className="w-3 h-3" /> Blocked
                        </span>
                      ) : (
                        <span className="inline-flex items-center gap-1.5 text-green-400 bg-green-500/10 px-3 py-1 rounded-full text-xs font-bold border border-green-500/20">
                          <ShieldCheck className="w-3 h-3" /> Active
                        </span>
                      )}
                    </td>
                    {activeTab === 'STUDENT' && (
                      <>
                        <td className="px-6 py-4">
                          <div className="flex flex-col gap-1">
                            {user.programSubscriptions && user.programSubscriptions.length > 0 ? (
                              user.programSubscriptions.map((sub: any) => {
                                const isActive = sub.status === 'ACTIVE' && new Date(sub.endDate) > new Date();
                                return (
                                  <div key={sub.id} className="flex items-center gap-2">
                                    <span className={`px-2 py-0.5 rounded text-[10px] font-bold ${isActive ? 'bg-brand-primary text-white' : 'bg-gray-200 text-gray-600'}`}>
                                      {isActive ? 'ACTIVE' : 'EXPIRED'}
                                    </span>
                                    <span className="text-xs font-medium text-brand-secondary">{sub.program?.title}</span>
                                  </div>
                                );
                              })
                            ) : (
                              <span className="text-gray-400 text-xs italic">No Subscriptions</span>
                            )}
                          </div>
                        </td>
                        <td className="px-6 py-4">
                          {hasDevice ? (
                            <div className="flex items-center gap-2 text-green-400 bg-green-400/5 w-fit px-3 py-1.5 rounded-lg border border-green-400/10">
                              <CheckCircle2 className="w-4 h-4" /> 
                              <span className="font-mono text-xs">{user.devices[0].deviceId.substring(0,8)}</span>
                            </div>
                          ) : (
                            <div className="flex items-center gap-2 text-orange-400 bg-orange-400/5 w-fit px-3 py-1.5 rounded-lg border border-orange-400/10">
                              <ShieldAlert className="w-4 h-4" /> Unbound
                            </div>
                          )}
                        </td>
                      </>
                    )}
                    <td className="px-6 py-4 text-right">
                      <div className="flex items-center justify-end gap-2 opacity-0 group-hover:opacity-100 transition-opacity">
                        {activeTab === 'STUDENT' && hasDevice && (
                          <button 
                            onClick={() => confirmRevocation(user.id)}
                            title="Revoke Device"
                            className="p-2 text-orange-400 hover:bg-orange-400/10 rounded-lg transition-colors"
                          >
                            <ShieldAlert className="w-4 h-4" />
                          </button>
                        )}
                        {activeTab === 'STUDENT' && (
                          <>
                            <button
                              onClick={async () => {
                                if(window.confirm('Reset face verification?')) {
                                  try {
                                    await adminApi.resetFace(user.id);
                                    Toast.fire({ icon: 'success', title: 'Face verification reset' });
                                  } catch (e: any) {
                                    Toast.fire({ icon: 'error', title: e.response?.data?.error || 'Failed to reset face' });
                                  }
                                }
                              }}
                              title="Reset Face Verification"
                              className="p-2 text-purple-400 hover:bg-purple-400/10 rounded-lg transition-colors"
                            >
                              <Scan className="w-4 h-4" />
                            </button>
                            <button
                              onClick={async () => {
                                if(window.confirm('Reset login limits?')) {
                                  try {
                                    await adminApi.resetLoginLimits(user.id);
                                    Toast.fire({ icon: 'success', title: 'Login limits reset' });
                                  } catch (e: any) {
                                    Toast.fire({ icon: 'error', title: e.response?.data?.error || 'Failed to reset logins' });
                                  }
                                }
                              }}
                              title="Reset Login Limits"
                              className="p-2 text-green-400 hover:bg-green-400/10 rounded-lg transition-colors"
                            >
                              <RefreshCw className="w-4 h-4" />
                            </button>
                          </>
                        )}
                        <button 
                          onClick={() => openEditModal(user)}
                          title="Edit Settings"
                          className="p-2 text-blue-400 hover:bg-blue-400/10 rounded-lg transition-colors"
                        >
                          <Edit2 className="w-4 h-4" />
                        </button>
                        <button 
                          onClick={() => handleDeleteUser(user.id)}
                          title="Delete User"
                          className="p-2 text-red-400 hover:bg-red-400/10 rounded-lg transition-colors"
                        >
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>

        {/* Mobile Cards View */}
        <div className={`md:hidden flex flex-col gap-4 p-4 pb-6 bg-white transition-opacity duration-200 ${isLoading ? 'opacity-60' : 'opacity-100'}`}>
          {users.length === 0 ? (
            <div className="py-12 text-center text-gray-500 bg-white rounded-2xl border border-brand-border">
              {isLoading ? (
                <>
                  <Loader2 className="w-10 h-10 mx-auto mb-4 text-brand-primary animate-spin" />
                  <p>Loading {activeTab.toLowerCase()}s...</p>
                </>
              ) : (
                <>
                  <Search className="w-10 h-10 mx-auto mb-4 opacity-20" />
                  <p>No {activeTab.toLowerCase()}s found.</p>
                </>
              )}
            </div>
          ) : null}

          {users.map(user => {
            const hasDevice = user.devices && user.devices.length > 0;
            return (
              <div key={user.id} className="bg-white border border-brand-border rounded-2xl p-5 shadow-lg relative overflow-hidden">
                {user.isPremium && <div className="absolute top-0 right-0 w-24 h-24 bg-brand-primary rounded-full blur-[50px] opacity-10 pointer-events-none"></div>}
                <div className="flex justify-between items-start mb-4 relative z-10">
                  <div className="flex items-center gap-3">
                    <div className="w-12 h-12 rounded-full bg-brand-blue-light flex items-center justify-center border border-brand-border">
                      <span className="font-bold text-lg text-brand-primary">
                        {user.email ? user.email.charAt(0).toUpperCase() : (user.phoneNumber ? user.phoneNumber.substring(user.phoneNumber.length - 2) : 'U')}
                      </span>
                    </div>
                    <div>
                      <p className="text-brand-secondary font-bold text-lg truncate max-w-[180px]">{user.email || user.phoneNumber || 'No Contact'}</p>
                      <p className="text-gray-500 text-xs font-mono">ID: {user.id.substring(0,8)}</p>
                    </div>
                  </div>
                </div>

                <div className="flex flex-wrap gap-2 mb-5 relative z-10">
                  {user.isBlocked ? (
                    <span className="inline-flex items-center gap-1.5 text-red-400 bg-red-500/10 px-3 py-1 rounded-full text-xs font-bold border border-red-500/20">
                      <Ban className="w-3 h-3" /> Blocked
                    </span>
                  ) : (
                    <span className="inline-flex items-center gap-1.5 text-green-400 bg-green-500/10 px-3 py-1 rounded-full text-xs font-bold border border-green-500/20">
                      <ShieldCheck className="w-3 h-3" /> Active
                    </span>
                  )}

                  {activeTab === 'STUDENT' && (
                    <>
                      {user.isPremium ? (
                        <span className="text-white bg-brand-primary px-3 py-1 rounded-full text-xs font-bold shadow-sm">
                          Premium
                        </span>
                      ) : (
                        <span className="text-gray-300 bg-white/10 px-3 py-1 rounded-full text-xs font-bold border border-brand-border">
                          Free Plan
                        </span>
                      )}
                      {hasDevice ? (
                        <span className="flex items-center gap-1.5 text-green-400 bg-green-400/5 px-3 py-1 rounded-full border border-green-400/10 text-xs font-mono">
                          <CheckCircle2 className="w-3 h-3" /> Bound
                        </span>
                      ) : (
                        <span className="flex items-center gap-1.5 text-orange-400 bg-orange-400/5 px-3 py-1 rounded-full border border-orange-400/10 text-xs">
                          <ShieldAlert className="w-3 h-3" /> Unbound
                        </span>
                      )}
                    </>
                  )}
                </div>

                <div className="grid grid-cols-2 sm:grid-cols-4 gap-2 pt-4 border-t border-brand-border relative z-10">
                  <button onClick={() => openEditModal(user)} className="flex items-center justify-center gap-2 py-2.5 bg-brand-light hover:bg-gray-200 rounded-xl text-brand-secondary font-medium text-sm transition-colors">
                    <Edit2 className="w-4 h-4 text-blue-400" /> Edit
                  </button>
                  {activeTab === 'STUDENT' && hasDevice && (
                    <button onClick={() => confirmRevocation(user.id)} className="flex items-center justify-center gap-2 py-2.5 bg-brand-light hover:bg-gray-200 rounded-xl text-brand-secondary font-medium text-sm transition-colors col-span-1">
                      <ShieldAlert className="w-4 h-4 text-orange-400" /> Revoke
                    </button>
                  )}
                  <button onClick={() => handleDeleteUser(user.id)} className={`flex items-center justify-center gap-2 py-2.5 bg-brand-light hover:bg-gray-200 rounded-xl text-red-400 font-medium text-sm transition-colors ${activeTab !== 'STUDENT' || !hasDevice ? 'col-span-1' : ''}`}>
                    <Trash2 className="w-4 h-4" /> Delete
                  </button>
                </div>
              </div>
            );
          })}
        </div>

        {/* AJAX Pagination Controls */}
        {renderPagination()}
      </div>

      {/* Add User Modal */}
      <Modal 
        isOpen={isAddModalOpen} 
        onClose={() => setIsAddModalOpen(false)} 
        title={`Add New ${activeTab === 'STUDENT' ? 'Student' : 'Admin'}`}
      >
        <div className="space-y-4">
            <div>
              <label className="block text-xs font-medium text-gray-500 mb-1.5">Full Name</label>
              <input 
                type="text"
                value={newUser.name}
                onChange={(e) => setNewUser({...newUser, name: e.target.value})}
                className="w-full bg-gray-50 border border-brand-border rounded-xl px-4 py-3 text-brand-secondary focus:outline-none focus:border-[#E2F835]/50 transition-colors"
                placeholder="John Doe"
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-gray-500 mb-1.5">Email Address</label>
              <input 
                type="email"
                value={newUser.email}
                onChange={(e) => setNewUser({...newUser, email: e.target.value})}
                className="w-full bg-gray-50 border border-brand-border rounded-xl px-4 py-3 text-brand-secondary focus:outline-none focus:border-[#E2F835]/50 transition-colors"
                placeholder="user@example.com"
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-gray-500 mb-1.5">Password</label>
              <input 
                type="password"
                value={newUser.password}
                onChange={(e) => setNewUser({...newUser, password: e.target.value})}
                className="w-full bg-gray-50 border border-brand-border rounded-xl px-4 py-3 text-brand-secondary focus:outline-none focus:border-[#E2F835]/50 transition-colors"
                placeholder="••••••••"
              />
            </div>
          <div className="pt-4 flex gap-3">
            <button
              onClick={() => setIsAddModalOpen(false)}
              className="flex-1 px-4 py-3 border border-brand-border rounded-xl text-gray-500 hover:bg-brand-light transition-colors font-medium"
            >
              Cancel
            </button>
            <button
              onClick={handleCreateUser}
              disabled={isCreating}
              className="flex-1 px-4 py-3 bg-brand-primary text-white rounded-xl hover:bg-[#d0e52b] transition-colors font-bold disabled:opacity-50"
            >
              {isCreating ? 'Creating...' : 'Create Account'}
            </button>
          </div>
        </div>
      </Modal>

      {/* Edit User Modal */}
      <Modal 
        isOpen={isEditModalOpen} 
        onClose={() => setIsEditModalOpen(false)} 
        title="Edit User Settings"
      >
        {selectedUser && (
          <div className="space-y-6">
            <div className="bg-gray-50 p-4 rounded-xl border border-brand-border flex flex-col gap-2">
              <div>
                <p className="text-xs text-gray-500 mb-0.5">User ID</p>
                <p className="font-mono text-brand-secondary text-sm">{selectedUser.id}</p>
              </div>
              <div>
                <p className="text-xs text-gray-500 mb-0.5">Role</p>
                <p className="text-brand-secondary text-sm font-bold bg-gray-200 px-2 py-0.5 rounded-md inline-block">{selectedUser.role}</p>
              </div>
              <div className="flex flex-col gap-1">
                <p className="text-xs text-gray-500 mb-0.5">Email</p>
                <input
                  type="email"
                  value={editEmail}
                  onChange={(e) => setEditEmail(e.target.value)}
                  className="w-full bg-white border border-brand-border rounded-lg px-3 py-2 text-brand-secondary text-sm focus:outline-none focus:border-brand-primary transition-colors"
                  placeholder="Enter email address"
                />
              </div>
            </div>

            <div className="space-y-4">

              {/* Monthly Subscriptions List */}
              {selectedUser.role !== 'ADMIN' && (
              <div className="p-4 bg-brand-light border border-brand-border rounded-xl space-y-4">
                <div>
                  <p className="text-brand-secondary font-medium">Monthly Program Subscriptions</p>
                  <p className="text-xs text-gray-500">View and reactivate expired program accesses.</p>
                </div>
                
                <div className="space-y-2 max-h-48 overflow-y-auto pr-2">
                  {selectedUser.programSubscriptions && selectedUser.programSubscriptions.length > 0 ? (
                    selectedUser.programSubscriptions.map((sub: any) => {
                      const isActive = sub.status === 'ACTIVE' && new Date(sub.endDate) > new Date();
                      return (
                        <div key={sub.id} className="flex items-center justify-between bg-white p-3 rounded-lg border border-brand-border">
                          <div>
                            <p className="text-sm font-bold text-brand-secondary">{sub.program?.title}</p>
                            <p className="text-xs text-gray-500">
                              {isActive ? 'Valid until ' : 'Expired on '} 
                              {new Date(sub.endDate).toLocaleDateString()}
                            </p>
                          </div>
                          {!isActive && (
                            <button 
                              onClick={() => {
                                setSelectedSubscription(sub);
                                setIsReactivateModalOpen(true);
                              }}
                              className="px-3 py-1.5 bg-brand-primary/10 text-brand-primary hover:bg-brand-primary hover:text-white rounded-lg text-xs font-bold transition-colors"
                            >
                              Reactivate
                            </button>
                          )}
                          {isActive && (
                            <span className="px-2 py-1 bg-green-100 text-green-700 rounded text-xs font-bold">ACTIVE</span>
                          )}
                        </div>
                      );
                    })
                  ) : (
                    <p className="text-sm text-gray-500 italic text-center py-2">No program subscriptions found.</p>
                  )}
                </div>
              </div>
              )}
              
              {/* Quick Actions */}
              {selectedUser.role !== 'ADMIN' && (
              <div className="flex flex-col gap-3 p-4 bg-gray-50 border border-gray-200 rounded-xl">
                <p className="text-gray-700 font-medium text-sm">Quick Actions</p>
                <div className="flex gap-3">
                  <button
                    type="button"
                    onClick={async () => {
                      if(window.confirm('Reset face verification for this user?')) {
                        try {
                          await adminApi.resetFace(selectedUser.id);
                          Toast.fire({ icon: 'success', title: 'Face verification reset' });
                        } catch (e: any) {
                          Toast.fire({ icon: 'error', title: e.response?.data?.error || 'Failed to reset face' });
                        }
                      }
                    }}
                    className="flex-1 px-4 py-2 bg-white border border-gray-300 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-50 transition-colors"
                  >
                    Reset Face Verification
                  </button>
                  <button
                    type="button"
                    onClick={async () => {
                      if(window.confirm('Reset daily/weekly login limits?')) {
                        try {
                          await adminApi.resetLoginLimits(selectedUser.id);
                          Toast.fire({ icon: 'success', title: 'Login limits reset' });
                        } catch (e: any) {
                          Toast.fire({ icon: 'error', title: e.response?.data?.error || 'Failed to reset logins' });
                        }
                      }
                    }}
                    className="flex-1 px-4 py-2 bg-white border border-gray-300 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-50 transition-colors"
                  >
                    Reset Login Limits
                  </button>
                </div>
              </div>
              )}

              <div className="flex items-center justify-between p-4 bg-red-500/5 border border-red-500/10 rounded-xl">
                <div>
                  <p className="text-red-400 font-medium">Block Account</p>
                  <p className="text-xs text-red-400/70">Prevent this user from logging in.</p>
                </div>
                <label className="relative inline-flex items-center cursor-pointer">
                  <input type="checkbox" className="sr-only peer" checked={isBlockedToggle} onChange={(e) => setIsBlockedToggle(e.target.checked)} />
                  <div className="w-11 h-6 bg-gray-700 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-gray-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-red-500"></div>
                </label>
              </div>
              
              {selectedUser.role !== 'ADMIN' && (
                <div className="flex flex-col gap-3 p-4 bg-gray-50 border border-gray-200 rounded-xl">
                  <div>
                    <p className="text-gray-700 font-medium text-sm">Assign Modules</p>
                    <p className="text-xs text-gray-500">Select programs this student has active access to.</p>
                  </div>
                  <div className="flex flex-col gap-2 max-h-48 overflow-y-auto">
                    {programs.map(program => (
                      <label key={program.id} className="flex items-center gap-2 cursor-pointer p-2 hover:bg-white rounded border border-transparent hover:border-gray-200">
                        <input 
                          type="checkbox" 
                          checked={selectedProgramIds.includes(program.id)} 
                          onChange={(e) => {
                            if (e.target.checked) {
                              setSelectedProgramIds([...selectedProgramIds, program.id]);
                            } else {
                              setSelectedProgramIds(selectedProgramIds.filter(id => id !== program.id));
                            }
                          }}
                          className="rounded border-gray-300 text-brand-primary focus:ring-brand-primary"
                        />
                        <span className="text-sm font-medium text-gray-700">{program.title}</span>
                      </label>
                    ))}
                    {programs.length === 0 && <p className="text-xs text-gray-500 italic">No programs available</p>}
                  </div>
                </div>
              )}

              <div className="p-4 bg-brand-light border border-brand-border rounded-xl space-y-2">
                <div>
                  <p className="text-brand-secondary font-medium">Change Password</p>
                  <p className="text-xs text-gray-500 mb-2">Leave blank to keep the current password.</p>
                </div>
                <input 
                  type="password"
                  placeholder="New Password"
                  value={newPassword}
                  onChange={(e) => setNewPassword(e.target.value)}
                  className="w-full bg-gray-50 border border-brand-border rounded-xl px-4 py-2 text-brand-secondary focus:outline-none focus:border-white/30 transition-colors text-sm"
                />
              </div>
            </div>
            
            <div className="flex gap-3 pt-4 border-t border-brand-border">
              <button
                type="button"
                onClick={() => setIsEditModalOpen(false)}
                className="flex-1 px-4 py-3 border border-brand-border rounded-xl text-gray-500 hover:text-brand-secondary hover:bg-brand-light transition-all font-medium"
              >
                Cancel
              </button>
              <button
                onClick={handleSaveUser}
                className="flex-1 px-4 py-3 bg-brand-primary text-white rounded-xl hover:bg-[#d0e52b] transition-all font-bold"
              >
                Save Changes
              </button>
            </div>
          </div>
        )}
      </Modal>

      {/* Danger Confirmation Modal for Device Revocation */}
      <Modal 
        isOpen={isConfirmModalOpen} 
        onClose={() => setIsConfirmModalOpen(false)} 
        title="Revoke Device Binding?"
      >
        <div className="space-y-4">
          <p className="text-gray-500">
            This action will unbind the current hardware device for this user. The next device they log into will become permanently bound to their account.
          </p>
          <div className="bg-orange-500/10 border border-orange-500/20 rounded-xl p-4 flex gap-3 text-orange-400 text-sm">
            <ShieldAlert className="w-5 h-5 flex-shrink-0" />
            <p>Only do this if the user has requested a device reset (e.g., they purchased a new phone).</p>
          </div>
          
          <div className="flex gap-3 pt-4">
            <button
              type="button"
              onClick={() => setIsConfirmModalOpen(false)}
              className="flex-1 px-4 py-3 border border-brand-border rounded-xl text-gray-500 hover:text-brand-secondary hover:bg-brand-light transition-all font-medium"
            >
              Cancel
            </button>
            <button
              onClick={handleRevokeDevice}
              className="flex-1 px-4 py-3 bg-orange-500 text-white rounded-xl hover:bg-orange-600 transition-all font-bold shadow-[0_0_15px_rgba(249,115,22,0.3)]"
            >
              Confirm Revocation
            </button>
          </div>
        </div>
      </Modal>
      {/* Reactivate Subscription Modal */}
      <Modal 
        isOpen={isReactivateModalOpen} 
        onClose={() => { setIsReactivateModalOpen(false); setSelectedSubscription(null); }} 
        title="Reactivate Program Access"
      >
        <div className="space-y-4">
          <p className="text-gray-500 text-sm">
            You are granting extended access to <strong className="text-brand-secondary">{selectedSubscription?.program?.title}</strong> for user <strong className="text-brand-secondary">{selectedUser?.email || selectedUser?.phoneNumber}</strong>.
          </p>
          
          <div>
            <label className="block text-xs font-medium text-gray-500 mb-1.5">Additional Access Days</label>
            <input 
              type="number"
              min="1"
              max="365"
              value={reactivationDays}
              onChange={(e) => setReactivationDays(parseInt(e.target.value) || 0)}
              className="w-full bg-gray-50 border border-brand-border rounded-xl px-4 py-3 text-brand-secondary focus:outline-none focus:border-brand-primary/50 transition-colors"
            />
          </div>
          
          <div>
            <label className="block text-xs font-medium text-gray-500 mb-1.5">Notes / Reason (Optional)</label>
            <textarea 
              rows={3}
              value={reactivationNotes}
              onChange={(e) => setReactivationNotes(e.target.value)}
              placeholder="e.g. Granted extra 30 days due to medical reasons..."
              className="w-full bg-gray-50 border border-brand-border rounded-xl px-4 py-3 text-brand-secondary focus:outline-none focus:border-brand-primary/50 transition-colors"
            />
          </div>
          
          <div className="flex gap-3 pt-4">
            <button
              type="button"
              onClick={() => { setIsReactivateModalOpen(false); setSelectedSubscription(null); }}
              className="flex-1 px-4 py-3 border border-brand-border rounded-xl text-gray-500 hover:text-brand-secondary hover:bg-brand-light transition-all font-medium"
            >
              Cancel
            </button>
            <button
              onClick={handleReactivate}
              disabled={isReactivating}
              className="flex-1 px-4 py-3 bg-brand-primary text-white rounded-xl hover:bg-[#d0e52b] transition-all font-bold disabled:opacity-50"
            >
              {isReactivating ? 'Reactivating...' : 'Confirm Reactivation'}
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
