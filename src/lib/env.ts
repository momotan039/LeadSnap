import { z } from 'zod';

const supabasePublicEnvSchema = z.object({
  url: z.string().url(),
  publishableKey: z.string().startsWith('sb_publishable_'),
});

export const getSupabasePublicEnv = () => {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const publishableKey = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;

  if (!url || !publishableKey) {
    throw new Error('Supabase public environment variables are missing');
  }

  return supabasePublicEnvSchema.parse({
    url,
    publishableKey,
  });
};

const supabaseSecretEnvSchema = z.object({
  secretKey: z.string().startsWith('sb_secret_'),
});

export const getSupabaseSecretEnv = () => {
  const secretKey = process.env.SUPABASE_SECRET_KEY;

  if (!secretKey) {
    throw new Error('Supabase secret environment variable is missing');
  }

  return supabaseSecretEnvSchema.parse({
    secretKey,
  });
};

const metaEnvSchema = z.object({
  appSecret: z.string(),
  verifyToken: z.string(),
  graphVersion: z.string(),
});

export const getMetaEnv = () => {
  const appSecret = process.env.META_APP_SECRET;
  const verifyToken = process.env.META_VERIFY_TOKEN;
  const graphVersion = process.env.META_GRAPH_VERSION;

  if (!appSecret || !verifyToken || !graphVersion) {
    throw new Error('Meta environment variables are missing');
  }

  return metaEnvSchema.parse({
    appSecret,
    verifyToken,
    graphVersion,
  });
};

const testWhatsappEnvSchema = z.object({
  phoneNumberId: z.string(),
  token: z.string(),
  recipient: z.string(),
});

export const getTestWhatsappEnv = () => {
  const phoneNumberId = process.env.WHATSAPP_TEST_PHONE_NUMBER_ID;
  const token = process.env.WHATSAPP_TEST_TOKEN;
  const recipient = process.env.WHATSAPP_TEST_RECIPIENT;

  if (!phoneNumberId || !token || !recipient) {
    throw new Error('Test WhatsApp environment variables are missing');
  }

  return testWhatsappEnvSchema.parse({
    phoneNumberId,
    token,
    recipient,
  });
};

const encryptionEnvSchema = z.object({
  encryptionKey: z.string().refine((key) => Buffer.from(key, 'base64').length === 32, {
    message: 'ENCRYPTION_KEY must decode to 32 bytes',
  }),
});

export const getEncryptionEnv = () => {
  const encryptionKey = process.env.ENCRYPTION_KEY;

  if (!encryptionKey) {
    throw new Error('Encryption key environment variable is missing');
  }

  return encryptionEnvSchema.parse({
    encryptionKey,
  });
};

const appEnvSchema = z.object({
  appUrl: z.string().url(),
});

export const getAppEnv = () => {
  const appUrl = process.env.APP_URL;

  if (!appUrl) {
    throw new Error('App URL environment variable is missing');
  }

  return appEnvSchema.parse({
    appUrl,
  });
};

const workflowEnvSchema = z.object({
  qstashToken: z.string().min(1),
  qstashUrl: z.string().url().optional(),
  followupDelaySeconds: z.coerce.number().default(86400),
});

export const getWorkflowEnv = () => {
  return workflowEnvSchema.parse({
    qstashToken: process.env.QSTASH_TOKEN,
    qstashUrl: process.env.QSTASH_URL || undefined,
    followupDelaySeconds: process.env.FOLLOWUP_DELAY_SECONDS || undefined,
  });
};

const devEnvSchema = z.object({
  devTenantId: z.string().uuid(),
});

export const getDevEnv = () => {
  const devTenantId = process.env.DEV_TENANT_ID;

  if (!devTenantId) {
    throw new Error('Dev tenant ID environment variable is missing');
  }

  return devEnvSchema.parse({
    devTenantId,
  });
};

const adminEnvSchema = z.object({
  adminUserId: z.string().uuid(),
});

export const getAdminEnv = () => {
  const adminUserId = process.env.ADMIN_USER_ID;

  if (!adminUserId) {
    throw new Error('Admin user ID environment variable is missing');
  }

  return adminEnvSchema.parse({
    adminUserId,
  });
};

