import { z } from 'zod';

/**
 * Strictly enforced user-writable modules.
 * Only `cab_share`, `sell_stuff`, and `anon_tea` accept student writes.
 */
export const USER_WRITABLE_ITEM_MODULES = ['cab_share', 'sell_stuff'] as const;
export const ALL_USER_WRITABLE_MODULES = ['cab_share', 'sell_stuff', 'anon_tea'] as const;

export function isUserWritableItemModule(moduleId: string): boolean {
  return (USER_WRITABLE_ITEM_MODULES as readonly string[]).includes(moduleId);
}

// Profanity & phishing-link filter
const BLOCKED_TERMS = [
  'fuck',
  'shit',
  'bitch',
  'asshole',
  'bastard',
  'slut',
  'whore',
  'dickhead',
  'kys',
  'kill yourself',
];

const PHISHING_PATTERNS = [
  /bit\.ly\//i,
  /tinyurl\.com\//i,
  /t\.co\//i,
  /ngrok/i,
  /free[-_]?nitro/i,
  /claim[-_]?prize/i,
  /crypto[-_]?airdrop/i,
  /login[-_]?verify/i,
  /upi[-_]?reward/i,
  /http:\/\/\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}/i,
];

export function checkContentSafety(text: string): { ok: true } | { ok: false; reason: string } {
  const normalized = text.toLowerCase();
  for (const term of BLOCKED_TERMS) {
    const regex = new RegExp(`\\b${term.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}\\b`, 'i');
    if (regex.test(normalized)) {
      return { ok: false, reason: 'Content contains prohibited profanity or harassment.' };
    }
  }
  for (const pattern of PHISHING_PATTERNS) {
    if (pattern.test(text)) {
      return { ok: false, reason: 'Suspicious or shortened external links are blocked for campus safety.' };
    }
  }
  return { ok: true };
}

export const CreateUserItemSchema = z.object({
  moduleId: z.enum(USER_WRITABLE_ITEM_MODULES),
  title: z.string().trim().min(3).max(120),
  description: z.string().trim().min(6).max(800),
  subtitle: z.string().trim().max(120).optional(),
  location: z.string().trim().max(120).optional(),
  priceLabel: z.string().trim().max(40).optional(),
  contactInfo: z.string().trim().min(3).max(120).optional(),
  imageUrl: z.string().trim().max(500).optional(),
  tags: z.array(z.string().trim().min(1).max(24)).max(5).optional().default([]),
  metadata: z
    .record(z.union([z.string().max(120), z.number(), z.boolean()]))
    .optional()
    .default({}),
  authorAlias: z.string().trim().min(2).max(40).optional(),
  turnstileToken: z.string().optional(),
});

export const CreateTeaPostSchema = z.object({
  alias: z
    .string()
    .trim()
    .min(4)
    .max(40)
    .regex(/^[A-Za-z ]+#\d{2,4}$/, 'Alias must follow format like "Midnight Owl #402"'),
  content: z.string().trim().min(8).max(500),
  tag: z.string().trim().min(2).max(24).optional().default('Campus'),
  turnstileToken: z.string().optional(),
});

export const ReactTeaSchema = z.object({
  reaction: z.enum(['spill', 'real', 'cap']),
});

export const ReportSchema = z.object({
  reason: z.string().trim().min(3).max(240),
  turnstileToken: z.string().optional(),
});

export const AdminModuleSchema = z.object({
  id: z
    .string()
    .trim()
    .min(2)
    .max(48)
    .regex(/^[a-z0-9_]+$/),
  title: z.string().trim().min(2).max(80),
  subtitle: z.string().trim().min(2).max(140),
  mode: z.enum(['day', 'night']),
  iconKey: z.string().trim().min(2).max(40),
  accentColor: z.string().trim().regex(/^#[0-9A-Fa-f]{6}$/),
  allowUserPosts: z.boolean(),
  isHidden: z.boolean().optional().default(false),
  order: z.number().int().min(0).max(999),
});

export const AdminModulePatchSchema = AdminModuleSchema.omit({ id: true }).partial();

export const AdminItemSchema = z.object({
  moduleId: z.string().trim().min(2).max(48),
  title: z.string().trim().min(2).max(120),
  description: z.string().trim().min(2).max(1500),
  subtitle: z.string().trim().max(140).optional(),
  location: z.string().trim().max(140).optional(),
  priceLabel: z.string().trim().max(60).optional(),
  contactInfo: z.string().trim().max(120).optional(),
  imageUrl: z.string().trim().max(500).optional(),
  tags: z.array(z.string().trim().min(1).max(32)).max(8).optional().default([]),
  metadata: z
    .record(z.union([z.string().max(160), z.number(), z.boolean()]))
    .optional()
    .default({}),
  isPinned: z.boolean().optional().default(false),
});

export const AdminItemPatchSchema = AdminItemSchema.partial();

export const WaiverUpdateSchema = z.object({
  title: z.string().trim().min(4).max(120),
  subtitle: z.string().trim().min(4).max(200),
  body: z.string().trim().min(30).max(4000),
  acceptButtonLabel: z.string().trim().min(3).max(60),
});
