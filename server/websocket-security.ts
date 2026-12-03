import crypto from "node:crypto";

interface VoiceSessionTicket {
  token: string;
  ownerId: string;
  expiresAt: number;
}

const VOICE_TICKET_TTL_MS = 30_000;
const MAX_PENDING_VOICE_TICKETS = 500;
const pendingVoiceTickets = new Map<string, VoiceSessionTicket>();

export function extractSessionTokenFromHeaders(headers: {
  authorization?: string | string[];
  cookie?: string | string[];
}): string | undefined {
  const authorization = Array.isArray(headers.authorization)
    ? headers.authorization[0]
    : headers.authorization;
  const cookieHeader = Array.isArray(headers.cookie)
    ? headers.cookie.join("; ")
    : headers.cookie;

  if (authorization?.startsWith("Bearer ")) {
    const token = authorization.slice(7).trim();
    return token || undefined;
  }
  if (!cookieHeader) return undefined;

  for (const part of cookieHeader.split(";")) {
    const [name, ...valueParts] = part.trim().split("=");
    if (name !== "ego_session") continue;
    try {
      const token = decodeURIComponent(valueParts.join("=")).trim();
      return token || undefined;
    } catch {
      return undefined;
    }
  }
  return undefined;
}

export function isAllowedWebSocketOrigin(
  originHeader: string | undefined,
  requestHost: string,
  configuredOrigins = ""
): boolean {
  if (!originHeader || !requestHost.trim()) return false;

  let origin: URL;
  try {
    origin = new URL(originHeader);
  } catch {
    return false;
  }
  if (origin.protocol !== "http:" && origin.protocol !== "https:") return false;

  const configured = configuredOrigins
    .split(",")
    .map((value) => value.trim())
    .filter(Boolean);
  if (configured.length > 0) {
    const allowedOrigins = new Set<string>();
    for (const value of configured) {
      try {
        allowedOrigins.add(new URL(value).origin);
      } catch {
        // Ignore malformed deployment configuration entries.
      }
    }
    return allowedOrigins.has(origin.origin);
  }

  const expectedHost = requestHost.split(",")[0].trim().toLowerCase();
  return origin.host.toLowerCase() === expectedHost;
}

function pruneExpiredTickets(now: number): void {
  for (const [ticket, record] of pendingVoiceTickets) {
    if (record.expiresAt <= now) pendingVoiceTickets.delete(ticket);
  }
  while (pendingVoiceTickets.size >= MAX_PENDING_VOICE_TICKETS) {
    const oldestTicket = pendingVoiceTickets.keys().next().value;
    if (!oldestTicket) break;
    pendingVoiceTickets.delete(oldestTicket);
  }
}

export function createVoiceSessionTicket(
  token: string,
  ownerId: string,
  now = Date.now()
): string {
  const cleanToken = token.trim();
  const cleanOwnerId = ownerId.trim();
  if (!cleanToken || !cleanOwnerId) {
    throw new Error("Token dan identitas Owner wajib tersedia untuk membuat tiket suara.");
  }

  pruneExpiredTickets(now);
  const ticket = crypto.randomBytes(32).toString("base64url");
  pendingVoiceTickets.set(ticket, {
    token: cleanToken,
    ownerId: cleanOwnerId,
    expiresAt: now + VOICE_TICKET_TTL_MS,
  });
  return ticket;
}

/** A ticket is removed before its expiry check, making every attempt one-time. */
export function consumeVoiceSessionTicket(
  ticket: string,
  now = Date.now()
): { token: string; ownerId: string } | null {
  const cleanTicket = ticket.trim();
  if (!cleanTicket) return null;

  const record = pendingVoiceTickets.get(cleanTicket);
  if (!record) return null;
  pendingVoiceTickets.delete(cleanTicket);

  if (record.expiresAt <= now) return null;
  return { token: record.token, ownerId: record.ownerId };
}
