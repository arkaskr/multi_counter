const mongoose = require('mongoose');

const GroupMemberSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
    email: {
      type: String,
      required: true,
      lowercase: true,
      trim: true,
    },
    name: {
      type: String,
      required: true,
      trim: true,
    },
    status: {
      type: String,
      enum: ['pending', 'accepted', 'rejected'],
      default: 'pending',
    },
    role: {
      type: String,
      enum: ['admin', 'member'],
      default: 'member',
    },
    joinedAt: {
      type: Date,
      default: Date.now,
    },
  },
  { _id: true }
);

const GroupSettlementSchema = new mongoose.Schema(
  {
    fromEmail: {
      type: String,
      required: true,
      lowercase: true,
      trim: true,
    },
    fromName: {
      type: String,
      required: true,
      trim: true,
    },
    toEmail: {
      type: String,
      required: true,
      lowercase: true,
      trim: true,
    },
    toName: {
      type: String,
      required: true,
      trim: true,
    },
    amount: {
      type: Number,
      required: true,
      min: 0.01,
    },
    settledByEmail: {
      type: String,
      required: true,
      lowercase: true,
      trim: true,
    },
    settledAt: {
      type: Date,
      default: Date.now,
    },
  },
  { _id: true }
);

const GroupSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      trim: true,
    },
    description: {
      type: String,
      default: '',
      trim: true,
    },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    createdByName: {
      type: String,
      required: true,
    },
    createdByEmail: {
      type: String,
      required: true,
      lowercase: true,
      trim: true,
    },
    members: [GroupMemberSchema],
    settlements: {
      type: [GroupSettlementSchema],
      default: [],
    },
  },
  {
    timestamps: true,
  }
);

// Indexes
GroupSchema.index({ 'members.email': 1 });
GroupSchema.index({ 'members.user': 1 });
GroupSchema.index({ createdBy: 1 });

module.exports = mongoose.model('Group', GroupSchema);

