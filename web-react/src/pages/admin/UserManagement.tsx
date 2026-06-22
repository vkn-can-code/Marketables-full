import React, { useEffect, useState } from 'react';
import { Search, ShieldAlert, CheckCircle2, Edit2, Ban, ShieldCheck, UserPlus, Trash2, Mail, GraduationCap, Users } from 'lucide-react';
import { adminApi } from '../../services/api';
import Modal from '../../components/Modal';
import { Toast, ThemedAlert } from '../../utils/alert';

export default function UserManagement() {
  const [users, setUsers] = useState<any[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  const [activeTab, setActiveTab] = useState<'STUDENT' | 'FACULTY'>('STUDENT');
  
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

  useEffect(() => {
    fetchUsers();
  }, []);

  const fetchUsers = () => {
    adminApi.getUsers()
      .then(data => {
        setUsers(data);
      })
      .catch(err => console.error('Failed to load users', err));
  };

  const handleCreateUser = async () => {
    if (!newUser.email && !newUser.phoneNumber) {
      Toast.fire({ icon: 'error', title: "Email or Phone required" });
      return;
    }
    setIsCreating(true);
    try {
      if (activeTab === 'FACULTY') {
        await adminApi.createFaculty(newUser);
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
    
    // Format date for datetime-local input
    if (user.premiumExpiry) {
      const d = new Date(user.premiumExpiry);
      const tzoffset = (new Date()).getTimezoneOffset() * 60000;
      const localISOTime = (new Date(d.getTime() - tzoffset)).toISOString().slice(0, 16);
      setPremiumExpiryDate(localISOTime);
    } else {
      setPremiumExpiryDate('');
    }
    
    setIsEditModalOpen(true);
  };

  const handleSaveUser = async () => {
    try {
      await adminApi.updateUser(selectedUser.id, { 
        isPremium: isPremiumToggle, 
        isBlocked: isBlockedToggle,
        premiumExpiry: premiumExpiryDate || null
      });
      setIsEditModalOpen(false);
      setSelectedUser(null);
      fetchUsers();
      Toast.fire({ icon: 'success', title: "User updated successfully" });
    } catch (err) {
      Toast.fire({ icon: 'error', title: "Failed to update user." });
    }
  };

  const currentList = users.filter(u => u.role === activeTab);
  
  const filteredUsers = currentList.filter(u => 
    u.id.toLowerCase().includes(searchQuery.toLowerCase()) || 
    (u.phoneNumber && u.phoneNumber.includes(searchQuery)) ||
    (u.email && u.email.toLowerCase().includes(searchQuery.toLowerCase()))
  );

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      <div className="flex justify-between items-end">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">User & Faculty Management</h1>
          <p className="text-gray-400">View registered students, manage faculty, and customize subscriptions.</p>
        </div>
        <div className="flex gap-4">
          <button 
            onClick={() => setIsAddModalOpen(true)}
            className="bg-[#E2F835] hover:bg-[#d0e52b] text-[#0B132B] px-5 py-2.5 rounded-xl font-bold flex items-center gap-2 transition-colors"
          >
            <UserPlus className="w-5 h-5" />
            Add {activeTab === 'STUDENT' ? 'Student' : 'Faculty'}
          </button>
        </div>
      </div>

      {/* Tabs */}
      <div className="flex gap-2 border-b border-white/10 pb-4">
        <button 
          onClick={() => setActiveTab('STUDENT')}
          className={`px-6 py-2 rounded-lg font-bold flex items-center gap-2 transition-colors ${
            activeTab === 'STUDENT' ? 'bg-white/10 text-white' : 'text-gray-500 hover:text-gray-300 hover:bg-white/5'
          }`}
        >
          <Users className="w-4 h-4" /> Students
        </button>
        <button 
          onClick={() => setActiveTab('FACULTY')}
          className={`px-6 py-2 rounded-lg font-bold flex items-center gap-2 transition-colors ${
            activeTab === 'FACULTY' ? 'bg-white/10 text-white' : 'text-gray-500 hover:text-gray-300 hover:bg-white/5'
          }`}
        >
          <GraduationCap className="w-4 h-4" /> Faculty
        </button>
      </div>

      <div className="bg-[#161616] border border-white/5 rounded-2xl overflow-hidden shadow-xl">
        <div className="p-6 border-b border-white/5 flex justify-between items-center bg-[#111111]/50">
          <div className="relative w-96">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-500" />
            <input 
              type="text" 
              placeholder="Search by ID, email, or phone..." 
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="w-full pl-10 pr-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white text-sm focus:outline-none focus:ring-2 focus:ring-[#E2F835]/50 transition-all"
            />
          </div>
          <button className="px-4 py-2 bg-white/5 hover:bg-white/10 border border-white/10 rounded-xl text-sm font-medium transition-all">
            Export CSV
          </button>
        </div>
        
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead className="bg-[#111111] text-gray-400 text-sm border-b border-white/10">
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
            <tbody className="divide-y divide-white/5 text-sm">
              {filteredUsers.length === 0 ? (
                <tr>
                  <td colSpan={5} className="px-6 py-12 text-center text-gray-500">
                    <div className="flex flex-col items-center justify-center">
                      <Search className="w-8 h-8 mb-4 opacity-20" />
                      <p>No {activeTab.toLowerCase()}s found matching your criteria.</p>
                    </div>
                  </td>
                </tr>
              ) : null}

              {filteredUsers.map(user => {
                const hasDevice = user.devices && user.devices.length > 0;
                return (
                  <tr key={user.id} className="hover:bg-white/5 transition-colors group">
                    <td className="px-6 py-4">
                      <div className="flex items-center gap-3">
                        <div className="w-10 h-10 rounded-full bg-gradient-to-br from-gray-800 to-gray-900 flex items-center justify-center border border-white/10">
                          <span className="font-bold text-gray-400">
                            {user.email ? user.email.charAt(0).toUpperCase() : (user.phoneNumber ? user.phoneNumber.substring(user.phoneNumber.length - 2) : 'US')}
                          </span>
                        </div>
                        <div>
                          <p className="text-white font-medium">{user.email || user.phoneNumber || 'No Contact'}</p>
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
                          {user.isPremium ? (
                            <div>
                              <span className="text-[#0B132B] bg-[#E2F835] px-3 py-1 rounded-full text-xs font-bold shadow-[0_0_10px_rgba(226,248,53,0.2)] inline-block mb-1">
                                Premium
                              </span>
                              {user.premiumExpiry && (
                                <p className="text-[10px] text-gray-500 uppercase">Exp: {new Date(user.premiumExpiry).toLocaleDateString()}</p>
                              )}
                            </div>
                          ) : (
                            <span className="text-gray-300 bg-white/10 px-3 py-1 rounded-full text-xs font-bold border border-white/10">
                              Free Plan
                            </span>
                          )}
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
      </div>

      {/* Add User Modal */}
      <Modal 
        isOpen={isAddModalOpen} 
        onClose={() => setIsAddModalOpen(false)} 
        title={`Add New ${activeTab === 'STUDENT' ? 'Student' : 'Faculty'}`}
      >
        <div className="space-y-4">
          <div>
            <label className="block text-xs font-medium text-gray-400 mb-1.5">Email Address</label>
            <input 
              type="email"
              value={newUser.email}
              onChange={(e) => setNewUser({...newUser, email: e.target.value})}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#E2F835]/50 transition-colors"
              placeholder="user@example.com"
            />
          </div>
          {activeTab === 'STUDENT' && (
            <div>
              <label className="block text-xs font-medium text-gray-400 mb-1.5">Phone Number (Optional)</label>
              <input 
                type="text"
                value={newUser.phoneNumber}
                onChange={(e) => setNewUser({...newUser, phoneNumber: e.target.value})}
                className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#E2F835]/50 transition-colors"
                placeholder="+1234567890"
              />
            </div>
          )}
          <div>
            <label className="block text-xs font-medium text-gray-400 mb-1.5">Password</label>
            <input 
              type="password"
              value={newUser.password}
              onChange={(e) => setNewUser({...newUser, password: e.target.value})}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#E2F835]/50 transition-colors"
              placeholder="••••••••"
            />
          </div>
          <div className="pt-4 flex gap-3">
            <button
              onClick={() => setIsAddModalOpen(false)}
              className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:bg-white/5 transition-colors font-medium"
            >
              Cancel
            </button>
            <button
              onClick={handleCreateUser}
              disabled={isCreating}
              className="flex-1 px-4 py-3 bg-[#E2F835] text-[#0B132B] rounded-xl hover:bg-[#d0e52b] transition-colors font-bold disabled:opacity-50"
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
            <div className="bg-[#111111] p-4 rounded-xl border border-white/10 flex flex-col gap-2">
              <div>
                <p className="text-xs text-gray-500 mb-0.5">User ID</p>
                <p className="font-mono text-white text-sm">{selectedUser.id}</p>
              </div>
              <div className="flex gap-8">
                <div>
                  <p className="text-xs text-gray-500 mb-0.5">Email</p>
                  <p className="text-white text-sm">{selectedUser.email || 'N/A'}</p>
                </div>
                <div>
                  <p className="text-xs text-gray-500 mb-0.5">Phone</p>
                  <p className="text-white text-sm">{selectedUser.phoneNumber || 'N/A'}</p>
                </div>
              </div>
            </div>

            <div className="space-y-4">
              <div className="p-4 bg-white/5 border border-white/10 rounded-xl space-y-4">
                <div className="flex items-center justify-between">
                  <div>
                    <p className="text-white font-medium">Premium Subscription</p>
                    <p className="text-xs text-gray-400">Manually grant or revoke premium access.</p>
                  </div>
                  <label className="relative inline-flex items-center cursor-pointer">
                    <input type="checkbox" className="sr-only peer" checked={isPremiumToggle} onChange={(e) => setIsPremiumToggle(e.target.checked)} />
                    <div className="w-11 h-6 bg-gray-700 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-gray-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-[#E2F835]"></div>
                  </label>
                </div>
                
                {isPremiumToggle && (
                  <div className="pt-2 border-t border-white/10">
                    <label className="block text-xs font-medium text-[#E2F835] mb-1.5">Customize Expiry Date (Optional)</label>
                    <input 
                      type="datetime-local" 
                      value={premiumExpiryDate}
                      onChange={e => setPremiumExpiryDate(e.target.value)}
                      className="w-full bg-[#111111] border border-[#E2F835]/30 rounded-xl px-4 py-2 text-white focus:outline-none focus:border-[#E2F835] transition-colors text-sm"
                    />
                    <p className="text-[10px] text-gray-500 mt-1">Leave blank for lifetime premium.</p>
                  </div>
                )}
              </div>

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
            </div>
            
            <div className="flex gap-3 pt-4 border-t border-white/10">
              <button
                type="button"
                onClick={() => setIsEditModalOpen(false)}
                className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:text-white hover:bg-white/5 transition-all font-medium"
              >
                Cancel
              </button>
              <button
                onClick={handleSaveUser}
                className="flex-1 px-4 py-3 bg-[#E2F835] text-[#0B132B] rounded-xl hover:bg-[#d0e52b] transition-all font-bold"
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
          <p className="text-gray-400">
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
              className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:text-white hover:bg-white/5 transition-all font-medium"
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
    </div>
  );
}
