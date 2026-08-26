import React from 'react';
import { motion } from 'framer-motion';

const UsersList = () => {
  return (
    <motion.div
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      className="space-y-6"
    >
      <div>
        <h2 className="text-2xl font-bold text-brand-secondary">Users Management</h2>
        <p className="text-gray-500">View and manage registered students.</p>
      </div>
      
      <div className="bg-[#1a1a1a] border border-brand-border rounded-2xl p-8 text-center text-gray-500">
        <p>User list table implementation goes here...</p>
      </div>
    </motion.div>
  );
};

export default UsersList;
